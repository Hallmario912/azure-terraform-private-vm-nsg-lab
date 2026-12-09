# Project 19 · Deploying a Private Azure VM and Verifying SSH Access Rules

I used Terraform to deploy an Ubuntu VM in a private Azure subnet and tested a specific access requirement: permit inbound SSH from one private IP while keeping other inbound traffic blocked. Azure Network Watcher identified the rule that matched each test. Changing just the source IP or the destination port turned an **Allow** into a **Deny**.

## Deployment and placement

When Azure reported subscription restrictions for my first choice, `Standard_D2s_v6`, I paused the deployment and asked Copilot to find the next best VM size that could run Ubuntu 24.04 with Trusted Launch. I wanted to keep the lab in East US 2 if a compatible size was available there.

Copilot returned `Standard_D2as_v6`. I reviewed the checks: its VM family had 10 vCPUs free, the VM needed two, and zone 2 was outside the listed restrictions. With the two-hour estimate at about $0.19 including the OS disk, I approved the revised Terraform plan.

| Component | Deployed configuration |
|---|---|
| Resource group | `rg-p19-terraform` in East US 2, zone 2 for the VM |
| Compute | `vm-project19-eastus2`, `Standard_D2as_v6`, Ubuntu 24.04 LTS, Trusted Launch |
| Storage | 32 GiB Standard SSD LRS OS disk |
| Network | VNet `10.19.0.0/16`, subnet `snet-vm` at `10.19.1.0/24` |
| VM access | Private IP `10.19.1.4`, SSH public-key authentication, no public IP |
| Security boundary | `nsg-project19-eastus2` attached to the VM’s network interface |

The initial apply added eight Terraform resources. The portal overview shows five top-level Azure resources: the VM, OS disk, network interface, network security group (NSG), and VNet.

![Project 19 resource group and its top-level Azure resources](screenshots/02-deployed-resource-group.png)

## FinOps: estimating and controlling lab costs

Before deployment, I estimated the cost of a two-hour lab in East US 2. Using the Linux pay-as-you-go rates quoted during planning, the original `Standard_D2s_v6` option came to about **$0.21** with its OS disk. The deployed `Standard_D2as_v6` came to about **$0.19**. Subscription availability drove the SKU change; the lower estimated compute cost was a secondary benefit.

| Scenario for the deployed VM | VM compute at $0.0908/hour | 32 GiB Standard SSD LRS at $2.40 per 730 hours | Estimated total (USD) |
|---|---:|---:|---:|
| Run for two hours, then delete the lab | $0.1816 | $0.0066 | **$0.19** |
| Leave the lab running for 730 hours | $66.28 | $2.40 | **$68.68** |
| Keep the VM deallocated for 730 hours and retain its disk | $0.00 | $2.40 | **$2.40** |

These planning estimates use a 730-hour month and exclude free-trial credits, taxes, disk transactions, and outbound data transfer. Actual billed cost was not measured. Pricing references: [Azure Retail Prices API](https://learn.microsoft.com/en-us/rest/api/cost-management/retail-prices/azure-retail-prices) and [Azure managed disk pricing](https://azure.microsoft.com/en-us/pricing/details/managed-disks/).

I used the tags `project = 19`, `environment = lab`, and `managed_by = terraform` on the resource group and supported resources to identify the lab for cost review. The main cost control was its lifetime: after collecting the test results, I destroyed the VM and its managed OS disk and verified removal of the resource group in the [cleanup check](#cleanup).

## Establishing the baseline

I started with a priority-4096 inbound rule, `deny-all-inbound`. It matched traffic from any source to any destination port.

![Baseline NSG with deny-all-inbound at priority 4096](screenshots/03-nsg-before.png)

I used **Network Watcher IP flow verify** to evaluate inbound TCP from `10.19.1.10:50000` to the VM at `10.19.1.4:22`. The result named `securityRules/deny-all-inbound` as the reason SSH was blocked.

![Baseline IP flow verification denied SSH](screenshots/04-ssh-denied-before.png)

## Making one Terraform change

I added `allow-ssh-test-source` at priority **100**. It matched exactly one source address (`10.19.1.10/32`), one destination address (`10.19.1.4/32`), and TCP destination port **22**. I reviewed the plan before applying it: **1 to add, 0 to change, 0 to destroy**.

![Terraform plan for the scoped SSH exception](screenshots/05-ssh-exception-plan.png)

After apply, the NSG showed both rules. Azure evaluated priority 100 first. Traffic outside that exception continued to the priority-4096 deny rule.

![NSG after adding the scoped SSH exception](screenshots/06-nsg-after.png)

## Verifying the result

I kept the VM address and source port fixed and changed one input at a time. These are NSG policy decisions for the specified packets. An end-to-end SSH login was outside the scope of the test.

| Test after apply | Source | Destination | Decision | Matching rule |
|---|---|---|---|---|
| Repeat the baseline SSH test | `10.19.1.10:50000` | `10.19.1.4:22` | **Allow** | `allow-ssh-test-source` |
| Change only the source IP | `10.19.1.11:50000` | `10.19.1.4:22` | **Deny** | `deny-all-inbound` |
| Change only the destination port from the first test | `10.19.1.10:50000` | `10.19.1.4:80` | **Deny** | `deny-all-inbound` |

![IP flow results for allowed and denied SSH sources](screenshots/07-ssh-source-comparison.png)

![IP flow verification denied TCP port 80](screenshots/08-port-80-denied.png)

## Cleanup

I reviewed the destroy plan for all nine Terraform resources in `rg-p19-terraform`. The ninth resource was the SSH exception added after the initial deployment.

![Terraform destroy preview for Project 19](screenshots/09-destroy-preview.png)

Terraform reported nine resources destroyed. After cleanup, `terraform state list` returned no resources, and `az group exists --name rg-p19-terraform` returned `false`.

## Reviewing or recreating the lab

The published configuration includes both NSG rules. From the repository directory, use an authenticated Azure CLI session and run:

```powershell
terraform init
terraform fmt -check
terraform validate
terraform plan
```

Check the selected subscription, current VM-family quota, zone availability, and resolved Ubuntu image before approving an apply. The image uses Canonical’s `latest` alias. The NIC receives a dynamic private IP, so verify that its address matches the destination in the SSH rule when recreating the lab.

The default SSH public-key path is `~/.ssh/id_rsa.pub`. Set `admin_ssh_public_key_path` to use another key and `subscription_id` to override the local CLI subscription. The provider uses `resource_provider_registrations = "none"`. Review and approve deployment and destruction separately. Keep local state, plans, credentials, and `.tfvars` files out of version control, and retain `.terraform.lock.hcl` for reproducible provider selection.
