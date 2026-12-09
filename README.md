# Project 19 - Azure VNet, NSG, and Linux VM

This Terraform lab provisioned a private Ubuntu VM and its network security
controls in East US 2. The deployment was tested and then destroyed. **The
Azure resource group `rg-p19-terraform` currently does not exist.** The
screenshots below document the historical deployment and checks; they do not
represent live resources.

## Architecture

- Resource group: `rg-p19-terraform`
- Region and zone: East US 2 (`eastus2`), zone 2
- VM: `Standard_D2as_v6`, Canonical Ubuntu 24.04 LTS, Trusted Launch enabled
- Network: VNet `10.19.0.0/16`, subnet `10.19.1.0/24`
- VM NIC: private IP `10.19.1.4` during the lab; no public IP
- OS disk: 32 GiB Standard SSD LRS
- NSG: associated with the VM NIC

The VM image reference uses Canonical's `latest` alias. Verify the current
Ubuntu 24.04 image version and availability before recreating the lab.

The VM uses SSH public-key authentication. By default Terraform reads the
public key at `~/.ssh/id_rsa.pub`; override `admin_ssh_public_key_path` for a
different key path.

## Read-only review

Run these commands from this directory:

```powershell
terraform init
terraform fmt -check
terraform validate
terraform plan
```

The AzureRM provider sets
`resource_provider_registrations = "none"` so Terraform will not register
Azure resource providers. Review the plan before any deployment. Do not run
`terraform apply` or `terraform destroy` without explicit approval.

The resource group is named `rg-p19-terraform`. By default, AzureRM uses the
subscription from your local Azure CLI context. To select a different one, set
`subscription_id` with a local, untracked `terraform.tfvars` file or
`-var="subscription_id=<your-subscription-guid>"`.

## Deployment preflight

The selected VM family quota was checked before deployment, and zone 2 was
outside the subscription-restricted zones.

## Deployed infrastructure

The Azure portal showed five top-level resources in the resource group: VM,
NIC, NSG, managed OS disk, and VNet. Terraform also managed the resource group,
subnet, NSG rules, and NIC-to-NSG association; these different views explain
why resource counts differ.

![Project 19 resource group and its top-level Azure resources](screenshots/02-deployed-resource-group.png)

## Baseline inbound policy

The baseline NSG had a custom priority-4096 `deny-all-inbound` rule.

![Baseline NSG with deny-all-inbound at priority 4096](screenshots/03-nsg-before.png)

Before adding the scoped exception, Network Watcher denied SSH from
`10.19.1.10:50000` to `10.19.1.4:22`.

![Baseline IP flow verification denied SSH](screenshots/04-ssh-denied-before.png)

## Scoped SSH exception

A reviewed Terraform plan added one rule: priority-100
`allow-ssh-test-source`, allowing inbound TCP port 22 only from
`10.19.1.10/32` to `10.19.1.4/32`. The priority-4096 deny remains in place.

![Terraform plan for the scoped SSH exception](screenshots/05-ssh-exception-plan.png)

After deployment, the NSG showed the allow rule above the deny rule.

![NSG after adding the scoped SSH exception](screenshots/06-nsg-after.png)

The test addresses are private lab IPs. The allow rule does not expose SSH to
the public internet. The VM NIC used dynamic private IP allocation during the
lab, while this test rule targets `10.19.1.4/32`; update the rule or configure
a stable private IP if recreating the VM and its address changes.

## Verify the exception

Network Watcher allowed the `.10` source to TCP/22 and denied the `.11` source
to the same destination. These checks evaluate NSG rules; they do not verify
that an SSH login or end-to-end network connection succeeds.

![IP flow results for allowed and denied SSH sources](screenshots/07-ssh-source-comparison.png)

Changing only the destination port to TCP/80 from the allowed source resulted
in a deny.

![IP flow verification denied TCP port 80](screenshots/08-port-80-denied.png)

## Cleanup

The destroy preview showed nine Terraform-managed resources to remove, all in
`rg-p19-terraform`.

![Terraform destroy preview for Project 19](screenshots/09-destroy-preview.png)

The reviewed destroy completed successfully: Terraform reported nine resources
destroyed, `terraform state list` returned no resources, and Azure CLI confirmed
that `rg-p19-terraform` no longer exists.

## GitHub hygiene

Do not commit Terraform state, plan files, `.tfvars` files, or credentials.
Keep `.terraform.lock.hcl` so provider selections remain reproducible. The
subscription ID is not hard-coded in the published Terraform configuration.
