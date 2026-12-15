#!/usr/bin/env python3
"""Static policy checks. This script makes no Azure API calls."""

from __future__ import annotations

import ipaddress
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
REPO_ROOT = ROOT.parents[1]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise AssertionError(message)


def main() -> int:
    terraform = ROOT / "terraform"
    main_tf = (terraform / "main.tf").read_text(encoding="utf-8")
    variables = (terraform / "variables.tf").read_text(encoding="utf-8")
    versions = (terraform / "versions.tf").read_text(encoding="utf-8")
    packer = (ROOT / "packer" / "windows-server-2022.pkr.hcl").read_text(encoding="utf-8")
    workflow = (REPO_ROOT / ".github" / "workflows" / "windows-re-lab-validate.yml").read_text(encoding="utf-8")
    policy = json.loads((ROOT / "policies" / "isolation-policy.json").read_text(encoding="utf-8"))
    azure_policy = json.loads((ROOT / "policies" / "azure-policy-no-public-ip.json").read_text(encoding="utf-8"))

    require('variable "provisioning_approved"' in variables and "default     = false" in variables,
            "Provisioning must default to false.")
    require("I_AUTHORIZE_BILLABLE_AZURE_RESOURCES" in variables,
            "Approval phrase missing.")
    require('variable "allow_internet_egress"' in variables and
            "default     = false" in variables[variables.find('variable "allow_internet_egress"'):],
            "Internet egress must default to false.")
    require("delete_os_disk_on_deletion = false" in versions and "prevent_destroy = true" in main_tf,
            "Persistent disks/resources must be protected.")
    require("public_ip_address_id" not in main_tf.split('resource "azurerm_network_interface" "vm"')[1].split('resource "azurerm_windows_virtual_machine"')[0],
            "Workload NIC must not have a public IP.")
    require('destination_port_range      = "3389"' in main_tf and
            'source_address_prefix       = "10.42.0.0/26"' in main_tf,
            "RDP must be restricted to Bastion subnet.")
    require("Deny-lateral-VNet-inbound" in main_tf,
            "Lateral VNet ingress deny rule missing.")
    require('destination_port_range      = "5986"' in main_tf and
            'source_address_prefix       = "10.42.3.0/24"' in main_tf,
            "Packer WinRM must be restricted to runner subnet.")
    require("AzureBastionSubnet" in main_tf and '"10.42.0.0/26"' in main_tf,
            "Bastion subnet /26 missing.")
    require(bool(re.search(r"(?m)^\s*secure_boot_enabled\s*=\s*true\s*$", main_tf)) and
            bool(re.search(r"(?m)^\s*vtpm_enabled\s*=\s*true\s*$", main_tf)),
            "Trusted Launch must be enabled.")
    require("private_virtual_network_with_public_ip = false" in packer,
            "Packer builder must not create a public IP.")
    gallery = (terraform / "gallery.tf").read_text(encoding="utf-8")
    require(bool(re.search(r"(?m)^\s*trusted_launch_supported\s*=\s*true\s*$", gallery)),
            "Gallery must support Trusted Launch.")
    require("shared_image_gallery_destination" in packer and "managed_image_name" not in packer,
            "Packer must publish directly to Compute Gallery.")
    require(not (terraform / "backend.tf").exists(),
            "CI must not activate the remote backend.")
    free = json.loads((ROOT / "policies" / "free-only.json").read_text(encoding="utf-8"))
    require(free["mode"] == "FREE_ONLY" and free["azure_deployment_enabled"] is False,
            "FREE_ONLY must remain non-deployable pending account evidence.")
    require(bool(re.search(r"(?m)^\s*deploy\s*=\s*false\s*$", main_tf)),
            "Legacy paid topology must be unconditionally blocked.")
    candidate = free["azure_candidate"]
    require(candidate["bastion_sku"] == "Developer" and candidate["public_ip_count"] == 0,
            "FREE_ONLY requires Bastion Developer without public IP.")
    require(candidate["os_disk"]["max_gib"] == 64 and candidate["additional_data_disks"] == 0,
            "FREE_ONLY disk candidate must stay within the stated P6 limit.")
    require(all(candidate[key] is False for key in ("compute_gallery", "packer_build", "private_runner", "remote_backend_creation", "paid_marketplace")) and candidate["snapshots"] == 0,
            "Optional billable infrastructure is prohibited.")
    require(policy["azure_policy_assignment_created"] is False,
            "Azure Policy must not be assigned automatically.")
    require(azure_policy["properties"]["policyRule"]["then"]["effect"] == "[parameters('effect')]",
            "Azure Policy effect parameter missing.")

    ranges = policy["network"]
    parsed = {name: ipaddress.ip_network(cidr) for name, cidr in ranges.items()}
    require(parsed["bastion"].prefixlen <= 26, "Bastion subnet must be /26 or larger.")
    for name, subnet in parsed.items():
        require(subnet.subnet_of(parsed["vnet"]), f"{name} subnet must be inside VNet.")
    names = [name for name in parsed if name != "vnet"]
    for index, left in enumerate(names):
        for right in names[index + 1:]:
            require(not parsed[left].overlaps(parsed[right]), f"Subnets {left} and {right} overlap.")

    forbidden = ("terraform apply", "terraform plan", "packer build", "azure/login", "id-token: write", "secrets.")
    workflow_lower = workflow.lower()
    for token in forbidden:
        require(token not in workflow_lower, f"Workflow contains forbidden deployment/auth token: {token}")
    require("permissions:" in workflow and "contents: read" in workflow,
            "Workflow must use read-only repository permissions.")

    print("PASS COST-001: FREE_ONLY blocks all legacy paid provisioning")
    print("PASS NET-001/002/003: no VM public IP; Bastion-only RDP; lateral ingress denied")
    print("PASS NET-004/005: Packer WinRM runner-only; Internet egress denied by default")
    print("PASS COMPUTE-001/DATA-001: Trusted Launch and persistent resources protected")
    print("PASS CI-001: validation-only workflow with no Azure credentials")
    print("PASS NETWORK-CIDR: subnets are inside VNet and do not overlap")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (AssertionError, KeyError, ValueError, json.JSONDecodeError) as exc:
        print(f"FAIL: {exc}", file=sys.stderr)
        raise SystemExit(1)
