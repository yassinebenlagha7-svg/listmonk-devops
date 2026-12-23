# 10 · Prove a saved list reached PostgreSQL

**Stage 10 of 16** · Demo workspace · [All stages](README.md)

Match one Listmonk list to a database query in Adminer.

> **How to explain it**
>
> Listmonk writes the record. Adminer gives me another way to read it. I can show a count without exposing any subscriber addresses.

## Prepare a private example

In an isolated workspace, open [Listmonk](https://yassinebl.tech/admin) and create an empty **private** list named `Club demo 742`. Use a unique name and adapt the query if necessary. Keep the campaign in draft. For a read-only presentation, prepare the list beforehand.

Open [Adminer](https://dbadmin.yassinebl.tech) privately. First complete the Traefik basic-auth prompt, then use the database login. The [Adminer manifest](../kubernetes/manifests/07-adminer.yaml) sets its default server.

| Field | Value |
|---|---|
| System | PostgreSQL |
| Server | `postgres` |
| Username | `listmonk` |
| Password | Application database credential from your private records |
| Database | `listmonk` |

## Run a read-only query

In **SQL command**, run the following against the [upstream schema](https://github.com/knadh/listmonk/blob/v6.2.0/schema.sql).

```sql
SELECT COUNT(*) AS matching_lists
FROM lists
WHERE name = 'Club demo 742';
```

Expect one row containing `1` for a unique prepared list. In a disposable lab, compare the count before and after saving the list. Zero suggests a different list name or database. More than one suggests duplicate names.

**What this proves** — the application and database interface can see the same saved record. Persistence after replacement needs its own test.

## Checkpoint

Show the list name in the app, the count in Adminer and the internal database Service from stage 07.

---

← [09 · Trace Traefik and HTTPS](09-traefik-tls.md) &nbsp; | &nbsp; [All stages](README.md) &nbsp; | &nbsp; [11 · Inspect Kubernetes in Portainer](11-portainer.md) →
