"""Check cross-file relationships offline. No cloud credentials needed."""
import os
from pathlib import Path
import re
import unittest

import yaml

ROOT = Path(__file__).resolve().parents[1]
KUBE = ROOT / "kubernetes"
NS = "listmonk-prod"
RESOURCES = [
    doc for path in sorted((KUBE / "manifests").glob("*.yaml"))
    for doc in yaml.safe_load_all(path.read_text()) if doc
]


def index(kind):
    return {(r["metadata"].get("namespace"), r["metadata"]["name"]): r["spec"]
            for r in RESOURCES if r["kind"] == kind}


DEPLOYS = index("Deployment")
SERVICES = index("Service")
ROUTES = index("IngressRoute")
CERTS = index("Certificate")
MIDDLEWARES = index("Middleware")
LAB = yaml.safe_load((ROOT / "docker-compose.yml").read_text())["services"]


class Stack(unittest.TestCase):
    def test_unique_resources(self):
        keys = [(r["kind"], r["metadata"].get("namespace"), r["metadata"]["name"])
                for r in RESOURCES]
        self.assertEqual(len(keys), len(set(keys)))
        self.assertTrue({"postgres", "listmonk", "adminer", "mailpit"} <=
                        {name for ns, name in DEPLOYS if ns == NS})
        self.assertTrue(DEPLOYS.keys() <= SERVICES.keys())

    def test_services_reach_the_right_pods_and_ports(self):
        for key, svc in SERVICES.items():
            with self.subTest(service=key):
                pod = DEPLOYS[key]["template"]
                self.assertEqual(svc.get("type", "ClusterIP"), "ClusterIP")
                self.assertTrue(svc["selector"])
                self.assertLessEqual(svc["selector"].items(), pod["metadata"]["labels"].items())
                ports = [p for c in pod["spec"]["containers"] for p in c["ports"]]
                for port in svc["ports"]:
                    target = port.get("targetPort", port["port"])
                    self.assertTrue(any(target in (p.get("name"), p["containerPort"]) for p in ports))

    def test_persistent_data_and_uploads(self):
        claims = index("PersistentVolumeClaim")
        for app, claim in [("postgres", "postgres-data"), ("listmonk", "listmonk-uploads")]:
            pod = DEPLOYS[NS, app]["template"]["spec"]
            self.assertIn((NS, claim), claims)
            mounted = {m["name"] for m in pod["containers"][0]["volumeMounts"]}
            self.assertTrue(any(v["name"] in mounted and
                                v.get("persistentVolumeClaim", {}).get("claimName") == claim
                                for v in pod["volumes"]))

    def test_schema_and_app_use_the_same_build(self):
        pod = DEPLOYS[NS, "listmonk"]["template"]["spec"]
        app = pod["containers"][0]
        self.assertEqual(pod["initContainers"][0]["image"], app["image"])
        for probe in ["livenessProbe", "readinessProbe"]:
            self.assertEqual(app[probe]["httpGet"]["path"], "/health")

    def test_routes_resolve_in_their_own_namespace(self):
        portainer = yaml.safe_load((KUBE / "portainer/values.yaml").read_text())
        ports = {key: {p["port"] for p in service["ports"]} for key, service in SERVICES.items()}
        ports["portainer", "portainer"] = {portainer["service"]["httpPort"]}
        for (ns, name), spec in ROUTES.items():
            with self.subTest(route=name):
                for route in spec["routes"]:
                    for mw in route.get("middlewares", []):
                        self.assertIn((ns, mw["name"]), MIDDLEWARES)
                    for svc in route["services"]:
                        if svc.get("kind") == "TraefikService":
                            self.assertIn(svc["name"], {"api@internal", "noop@internal"})
                        else:
                            self.assertIn(svc["port"], ports[ns, svc["name"]])

    def test_tls_and_admin_access(self):
        certificates = {(ns, spec["secretName"]): spec for (ns, _), spec in CERTS.items()}
        protected = {"adminer": "adminer-auth", "mailpit": "mailpit-auth",
                     "api@internal": "dashboard-auth"}
        seen = set()
        for (ns, name), spec in ROUTES.items():
            if "websecure" not in spec["entryPoints"]:
                continue
            with self.subTest(route=name):
                cert = certificates[ns, spec["tls"]["secretName"]]
                self.assertIn((None, cert["issuerRef"]["name"]), index("ClusterIssuer"))
                for route in spec["routes"]:
                    hosts = re.findall(r"Host\(`([^`]+)`\)", route["match"])
                    self.assertTrue(hosts)
                    self.assertLessEqual(set(hosts), set(cert["dnsNames"]))
                    for svc in route["services"]:
                        seen.add(svc["name"])
                        if svc["name"] in protected:
                            mw = protected[svc["name"]]
                            self.assertIn(mw, [m["name"] for m in route["middlewares"]])
                            self.assertIn("basicAuth", MIDDLEWARES[ns, mw])
        self.assertLessEqual(set(protected) | {"portainer", "listmonk"}, seen)
        self.assertNotIn("postgres", seen)

    def test_local_lab(self):
        self.assertEqual(set(LAB), {"listmonk", "adminer", "postgres", "mailpit"})
        self.assertNotIn("ports", LAB["postgres"])
        for svc in LAB.values():
            for binding in svc.get("ports", []):
                self.assertTrue(binding.startswith("127.0.0.1:"))
        self.assertEqual(LAB["postgres"]["environment"]["POSTGRES_PASSWORD"],
                         LAB["listmonk"]["environment"]["LISTMONK_db__password"])

    def test_executable_scripts(self):
        if os.name == "posix":
            for path in (ROOT / "scripts").glob("*.sh"):
                self.assertTrue(os.access(path, os.X_OK), path.name)


if __name__ == "__main__":
    unittest.main()
