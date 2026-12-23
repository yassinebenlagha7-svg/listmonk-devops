# 11 · Inspect Kubernetes in Portainer

**Stage 11 of 16** · Setup and inspection · [All stages](README.md)

Match Portainer's view to kubectl output.

> **How to explain it**
>
> Portainer shows the Kubernetes objects in a web interface. I can match a Deployment, image and replica count to the same resources in the terminal.

## First login

Open [Portainer](https://portainer.yassinebl.tech) privately. On a fresh install, initialize the administrator within the initial setup window. If the route is still waiting for DNS or TLS, use the [Portainer Service](../kubernetes/portainer/values.yaml) through a loopback forward on your own laptop.

```bash
kubectl -n portainer port-forward svc/portainer 19001:9000
```

Keep that terminal open. Visit [the local UI](http://127.0.0.1:19001), then stop the forward with Ctrl+C. This path bypasses the public route. If a brand-new installation times out before initialization, see the [first-start guidance](../README.md#deploying-from-scratch). For an initialized instance, use its existing login.

## Demonstrate a running instance

Select the Kubernetes environment, choose `listmonk-prod` and open **Applications → listmonk** or the workload view. Find the image and replica count. Avoid environment values and private settings.

```bash
kubectl -n portainer get deploy,svc,pvc
kubectl -n listmonk-prod get deploy listmonk -o wide
```

Portainer runs in its own namespace and requests 1 GiB for its state. Its internal Service uses port 9000, just like Listmonk. The [two host rules](../kubernetes/manifests/12-ingress-public.yaml) select different Services. Portainer uses its own authentication and an ingress rate limit.

**If the workload is missing**, compare the selected environment and namespace with the current kubectl context.

## Checkpoint

Portainer and kubectl show the same Deployment in listmonk-prod. Portainer's own storage appears separately in the portainer namespace.

---

← [10 · Prove a saved list reached PostgreSQL](10-adminer.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [12 · Capture a test email in Mailpit](12-mailpit.md) →
