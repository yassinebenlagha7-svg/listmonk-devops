# 13 · Verify the repository and live system

**Stage 13 of 16** · Read-only checks · [All stages](README.md)

Separate static tests, cluster checks and browser evidence.

> **How to explain it**
>
> CI checks the files on each push and pull request. I verify the deployed system separately, because valid configuration alone cannot show that a public URL works.

## Check the files

```bash
git log -1 --oneline
make test
```

Open [Actions](https://github.com/yassinebenlagha7-svg/listmonk-devops/actions/workflows/lint.yml) for the same commit. The [workflow](../.github/workflows/lint.yml) invokes [lint.sh](../scripts/lint.sh). To reproduce the full checks locally, install ShellCheck, yamllint, kubeconform and PyYAML, then run `make lint` with network access for schemas.

| Check | Example problem it catches |
|---|---|
| ShellCheck | A shell expression that expands incorrectly |
| yamllint | Inconsistent YAML indentation |
| kubeconform | An invalid Kubernetes field |
| [Eight Python tests](../tests/test_stack.py) | A selector misses its Pod, a route uses the wrong Service port or the installer image differs from the server |

## Check the deployed system privately

After confirming the context, use the project’s private `.env` and [verify.sh](../scripts/verify.sh).

```bash
kubectl config current-context
make verify
```

Read the output as well as the exit status. The script lists Pods, PVCs and certificates, compares public DNS with the load balancer IP, checks HTTPS responses, and prints redirect and internal health results. It accepts a 401 at an authentication gate. A successful exit alone cannot establish that every login or application feature works.

## Collect presentation evidence

Show the current build reference, ready workloads, Bound claims, router rules and one browser-level result. Keep screenshots free of credentials and real subscriber data. The workflow runs checks automatically. Image publishing and deployment remain separate commands.

## Checkpoint

Record the exact CI run, current cluster context and successful browser checks. Report a failed or skipped check accurately.

---

← [12 · Capture a test email in Mailpit](12-mailpit.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [14 · Present the project live](14-live-demo.md) →
