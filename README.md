# aws-three-tier-terraform

![terraform](https://github.com/Bla-vk/aws-three-tier-terraform/actions/workflows/terraform.yml/badge.svg)

A three-tier web application on AWS, written from scratch in Terraform: a load balancer in public subnets, a Flask app on an Auto Scaling group in private subnets, and a Multi-AZ MySQL database in isolated subnets. I deployed it, tested it live, and destroyed it.

This is a rebuild of an earlier project. The first version ([aws-3-tier-terraform](https://github.com/Bla-vk/aws-3-tier-terraform), a fork of an open-source example) was one flat folder with hard-coded values. This version is split into modules and adds the things I listed as "what I would do next": a second NAT gateway, a Multi-AZ database, an app that reads and writes the database, remote state with locking, HTTPS, load balancer health checks, and CI.

## Architecture

```mermaid
flowchart TB
    user([Internet]) -->|"80 redirects to 443"| alb

    subgraph vpc["VPC 10.0.0.0/16, region eu-west-2"]
        subgraph pub["Public subnets (2 AZs)"]
            alb["Application Load Balancer<br/>HTTPS listener + HTTP redirect"]
            nat1["NAT gateway, AZ a"]
            nat2["NAT gateway, AZ b"]
        end
        subgraph app["App subnets (2 AZs)"]
            asg["Auto Scaling group<br/>Flask + gunicorn on port 8000"]
        end
        subgraph db["Database subnets (2 AZs, no internet route)"]
            rds[("RDS MySQL 8.0<br/>Multi-AZ")]
        end
    end

    alb -->|"8000"| asg
    asg -->|"3306"| rds
    asg -.->|"outbound via NAT"| nat1
    asg -.-> nat2
    asg -.->|"reads DB password"| sm["Secrets Manager"]
```

| Layer    | What it is                                      | Who can reach it                                     |
| -------- | ----------------------------------------------- | ---------------------------------------------------- |
| Public   | Load balancer and NAT gateways                  | The internet reaches the load balancer on 80 and 443 |
| App      | EC2 servers, 2 to 4, spread over two AZs        | Only the load balancer, on port 8000                 |
| Database | RDS MySQL, primary and standby in different AZs | Only the app servers, on port 3306                   |

## What gets built

The dev environment is 49 resources, plus 5 for the state bucket.

| Module     | Resources                                                                                             |
| ---------- | ----------------------------------------------------------------------------------------------------- |
| `network`  | VPC, internet gateway, 6 subnets, 2 Elastic IPs, 2 NAT gateways, 4 route tables and 6 associations    |
| `security` | 3 security groups and their rules. Each tier only accepts traffic from the tier in front of it        |
| `alb`      | Load balancer, target group (health check on `/health`), HTTPS listener, HTTP-to-HTTPS redirect       |
| `database` | Subnet group and a Multi-AZ MySQL instance. RDS creates the password and stores it in Secrets Manager |
| `compute`  | IAM role and instance profile, launch template, Auto Scaling group, CPU scaling policy                |
| `envs/dev` | Self-signed certificate, two CloudWatch alarms, outputs, and the module wiring                        |

```text
.
├── app/                    Flask app and requirements
├── terraform/
│   ├── bootstrap/          S3 bucket for the Terraform state (applied once, never destroyed)
│   ├── modules/
│   │   ├── network/
│   │   ├── security/
│   │   ├── alb/
│   │   ├── database/
│   │   └── compute/
│   └── envs/dev/           Calls the modules; state lives in S3
└── .github/workflows/      CI
```

## Design decisions

- **Three subnet layers.** The database subnets have a route table with no route to the internet at all. The app subnets can only reach out through a NAT gateway.
- **One NAT gateway per Availability Zone.** If one AZ fails, the other keeps its own outbound path. It costs more, and that is the trade-off.
- **Security groups that point at other groups.** The app group allows port 8000 from the load balancer's group, and the database group allows 3306 from the app group. No CIDR ranges are involved.
- **No database password in the code or the state.** `manage_master_user_password = true` makes RDS create the password and keep it in Secrets Manager. The app servers read it at runtime through their instance role, which can read that one secret and nothing else.
- **`/health` does not touch the database.** If it did, a database failover would make the load balancer mark every server unhealthy at once. The page at `/` does check the database, so I can still see its state.
- **The load balancer decides who is healthy.** The Auto Scaling group uses `health_check_type = "ELB"`, so a server that fails its health check is replaced, not just kept running.
- **State in S3 with locking.** Versioned, encrypted, public access blocked, and `use_lockfile = true`, so no DynamoDB table is needed. The bucket is created by a separate `bootstrap` folder with `prevent_destroy`.
- **Modules take values in through variables and give them out through outputs.** Nothing inside a module reaches into another one.

## The app

A small Flask app run by gunicorn on port 8000. Terraform puts `app.py` into the servers' start-up script, so the servers need nothing but the AMI.

| Endpoint      | What it does                                                   |
| ------------- | -------------------------------------------------------------- |
| `GET /health` | Returns `{"status":"ok"}`. Used by the load balancer           |
| `GET /`       | Returns the server's hostname and whether the database answers |
| `POST /notes` | Saves a note (up to 500 characters)                            |
| `GET /notes`  | Lists the latest notes, with which server wrote each           |

## Run it yourself

This costs money while it runs: roughly $0.25 to $0.30 an hour (my estimate), mostly the Multi-AZ database, two NAT gateways and the load balancer. Apply it, test it, and destroy it in the same session.

```bash
export AWS_PROFILE=<your-profile> AWS_REGION=eu-west-2

# 1. State bucket, once
cd terraform/bootstrap
terraform init && terraform apply
terraform output state_bucket_name       # put this name in envs/dev/backend.tf

# 2. The environment
cd ../envs/dev
terraform init -lockfile=readonly
terraform plan -out=tfplan               # Plan: 49 to add
terraform apply tfplan                   # about 20 minutes; the database is the slow part

# 3. Test
ALB=$(terraform output -raw alb_dns_name)
curl -k https://$ALB/                    # -k because the certificate is self-signed

# 4. Clean up. Run destroy in envs/dev only, never in bootstrap
terraform destroy
```

## Results

I applied the stack once, ran these tests, and destroyed it.

| #   | Test                                             | Result                                                                                                                                                                                                                                      |
| --- | ------------------------------------------------ | ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| 1   | Plan                                             | `Plan: 49 to add, 0 to change, 0 to destroy` ([screenshot](screenshots/01-plan-49-to-add.png))                                                                                                                                              |
| 2   | HTTP redirects to HTTPS                          | `301` with a `Location: https://...` header ([screenshot](screenshots/02-http-redirect-301.png))                                                                                                                                            |
| 3   | HTTPS reaches the app and the database           | `"database":"ok"` ([screenshot](screenshots/03-https-database-ok.png))                                                                                                                                                                      |
| 4   | Write and read a note                            | Saved, then listed with the server that wrote it ([write](screenshots/04-note-saved.png), [read](screenshots/05-note-read-back.png))                                                                                                        |
| 5   | Bad input is rejected                            | `400` with an error message ([screenshot](screenshots/06-validation-400.png))                                                                                                                                                               |
| 6   | Both servers pass the load balancer health check | `healthy` twice ([screenshot](screenshots/07-targets-healthy.png))                                                                                                                                                                          |
| 7   | The database is not reachable from outside       | Connection to port 3306 from my laptop times out: `blocked` ([screenshot](screenshots/08-database-blocked.png))                                                                                                                             |
| 8   | Servers are replaced automatically               | The Auto Scaling group terminated bad servers and started new ones in both AZs; a different server answered afterwards ([instances](screenshots/10-servers-replaced-by-asg.png), [second server](screenshots/09-second-server-answers.png)) |
| 9   | Database failover                                | Forced with `aws rds reboot-db-instance --force-failover`; the app recovered and the saved note was still there ([command](screenshots/13-rds-failover-command.png))                                                                        |

The VPC resource map shows the three layers and a route table for each NAT gateway ([screenshot](screenshots/11-vpc-resource-map.png)). The RDS configuration shows Multi-AZ enabled with a secondary zone in `eu-west-2a` ([screenshot](screenshots/12-rds-multi-az.png)).

![Plan](screenshots/01-plan-49-to-add.png)
![VPC resource map](screenshots/11-vpc-resource-map.png)
![RDS Multi-AZ](screenshots/12-rds-multi-az.png)
![Healthy targets](screenshots/07-targets-healthy.png)

## Problems I hit

Writing this by hand taught me more than copying it did. These are the real ones.

| Problem                                   | What was wrong                                                                                                                                                                                 | What I learned                                                                                                                              |
| ----------------------------------------- | ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------------------------- |
| `init` looked for a provider called `azs` | A search and replace had turned `aws_vpc` into `azs_vpc` in nine places                                                                                                                        | Terraform takes the provider from the resource type's prefix                                                                                |
| `plan` said 23 to add, not 22             | I had put `count` on the database route table, so it made one per AZ                                                                                                                           | A plan count is a good first test, so I count resources by module                                                                           |
| Several security group errors             | Wrong resource types, a list where a string was needed, and `reference_security_group_id` instead of `referenced_security_group_id`                                                            | Read the exact argument names on the registry page                                                                                          |
| Three bugs a plan cannot see              | The app security group allowed port 8000 from itself instead of from the load balancer, a NAT route used `gateway_id` instead of `nat_gateway_id`, and ports were set on an all-protocols rule | The plan count was right and the code was still wrong, so I now read every rule                                                             |
| `apply` timed out                         | Terraform gave up waiting for the NAT gateways and load balancer after 10 minutes, even though they had been created, so it marked them as tainted                                             | I checked in AWS that all three were `available` or `active`, ran `terraform untaint` on them, and re-planned. That avoided rebuilding them |
| `502 Bad Gateway`, both targets unhealthy | `app.py` crashed at start-up: `os.environ(...)` with round brackets, a `DB_NAME` that was never defined, and a function called by the wrong name                                               | I read the service log on the server with Systems Manager. A syntax check passed; a name check would have caught all three                  |

The last row is why CI now runs `pyflakes` on the app. The fix rolled out as a new launch template version, and the Auto Scaling group replaced the servers.

## Supply chain: HashiCorp's CI incident

While I was building this, HashiCorp reported that attackers had run malicious jobs in its CI systems on 5 December 2026 and exposed internal credentials. Its investigation found no compromised release, but the advice was to pin versions. So:

- Every `.terraform.lock.hcl` is committed, so Terraform checks the provider checksums on each `init`.
- CI installs an exact Terraform version, not "latest".
- CI runs `terraform init -lockfile=readonly`, which fails if the lock file would change.
- I do not run `terraform init -upgrade` unless I mean to.

## CI

`.github/workflows/terraform.yml` runs on every pull request and every push to `main`:

- `terraform fmt -check`
- `terraform validate` for `bootstrap` and `envs/dev`, with a pinned Terraform version
- `pyflakes` on the app
- a Trivy scan of the Terraform. For now it only reports findings and does not fail the build

## Limits

- **The certificate is self-signed.** Browsers warn about it, so I test with `curl -k`. The private key is in the Terraform state, which is private and encrypted in S3. A real setup would use an ACM certificate for a domain I own.
- **Traffic between the load balancer and the servers is plain HTTP.** TLS ends at the load balancer.
- **The servers install their packages at boot** through the NAT gateways. That makes start-up slower and depends on the package index being up. Baking an image, or using containers, would fix this.
- **The alarms have no notification attached.** They show in CloudWatch, but nothing emails me.
- **The database is set up for easy clean-up.** `skip_final_snapshot = true` and `deletion_protection = false`. That is wrong for real data.
- **One environment.** There is only `dev`.
- **No web application firewall, no access logs, and no VPC endpoints.** All traffic to Secrets Manager and Systems Manager goes out through the NAT gateways.
- **The Trivy scan only reports.** I will read the findings and decide which to fix before making it block.

## What I would do next

- A public certificate and a real domain with Route 53.
- Bake the app into an image so servers start faster and need no internet to boot.
- Attach an SNS topic to the alarms.
- Run `terraform plan` on pull requests, signing in to AWS with OIDC.
- Pin the GitHub Actions to commit hashes.
- Add VPC endpoints for Secrets Manager and Systems Manager.
- Add a `prod` environment with its own state.
