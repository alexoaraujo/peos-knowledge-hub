import ipaddress
import json
import re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
p = json.loads((ROOT / "policies/isolation.json").read_text())
t = (ROOT / "terraform/main.tf").read_text()
packer = (ROOT / "packer/windows-server-2022.pkr.hcl").read_text()
workflow = (ROOT.parents[1] / ".github/workflows/windows-re-lab-aws-validate.yml").read_text()

def require(condition, message):
    if not condition:
        raise AssertionError(message)

require(p["mode"] == "FREE_ONLY" and not p["cloud_deployment_enabled"], "Cost gate")
require(re.search(r"(?m)^\s*deploy\s*=\s*false\s*$", t), "Deployment must stay disabled")
require(p["provider"] == "aws" and p["provider_scope"]["allowed_infrastructure_providers"] == ["aws"], "AWS-only lab")
require(p["provider_scope"]["execution_environment"] == "github-hosted-actions" and not p["provider_scope"]["local_execution_required"], "Cloud-only lab")
require(not (ROOT.parent / "windows-re-lab").exists(), "Retired alternate provider lab must not enter active tree")
require(not (ROOT.parents[1] / ".github/workflows/windows-re-lab-validate.yml").exists(), "Retired alternate provider workflow must not enter active tree")
toolkit = p["agent_toolkit"]
require(p["region"] == toolkit["project_region"] == "us-east-2", "Project region")
require(toolkit["toolkit_region"] == "us-east-1" and toolkit["cli_profile"] == "peos-winre", "Toolkit configuration")
require(toolkit["read_only_initial_use"] and not toolkit["paid_resources_authorized"], "Toolkit cost gate")
require(toolkit["execution_environment"] == "GITHUB_HOSTED_WINDOWS_RUNNER" and not toolkit["local_installation_required"] and not toolkit["ci_authenticated"], "Cloud only, no CI AWS auth")
cloud_workflow = (ROOT.parents[1] / ".github/workflows/windows-re-lab-aws-toolkit-cloud.yml").read_text()
require("runs-on: windows-2022" in cloud_workflow and "contents: read" in cloud_workflow and "persist-credentials: false" in cloud_workflow, "Standard cloud runner")
for forbidden in ("id-token: write", "configure-aws-credentials", "secrets.", "terraform apply", "packer build", "pull_request_target"):
    require(forbidden not in cloud_workflow.lower(), "Forbidden cloud workflow token: " + forbidden)
mcp = json.loads((ROOT / "config/aws-mcp.cloud.example.json").read_text())["mcpServers"]["aws-mcp"]
require(mcp["env"]["AWS_MCP_PROXY_PROFILES"] == "peos-winre" and "AWS_REGION=us-east-2" in mcp["args"], "Inactive MCP profile/region")
require("mcp-proxy-for-aws-cli@" + toolkit["proxy_version"] in mcp["args"], "Pinned proxy")
lock = json.loads((ROOT / "config/toolkit-source-lock.json").read_text())
require(lock["commit"] == toolkit["public_source_commit"] and lock["repository"] == "aws/agent-toolkit-for-aws", "Upstream custody")
for path in ("terraform/variables.tf", "terraform/backend.tf.example", "packer/windows-server-2022.pkr.hcl"):
    config = (ROOT / path).read_text()
    require("us-east-2" in config and "sa-east-1" not in config, "Region mismatch: " + path)
blocks = re.split(r'(?m)^resource "', t)[1:]
require(len(blocks) == 17, "Resource inventory changed; review mock coverage")
for block in blocks:
    require("local.deploy ?" in block or re.search(r"for_each\s*=\s*aws_subnet\.private", block), "Ungated resource")
require(not re.search(r'resource "aws_(internet_gateway|nat_gateway|eip|route)"', t), "No internet routes or public IP")
require(len(re.findall(r'associate_public_ip_address\s*=\s*false', t)) == 2, "Both instances private")
require(not re.search(r'0\.0\.0\.0/0|::/0', t), "No wildcard network rule")
require(len(re.findall(r'http_tokens\s*=\s*"required"', t)) == 2, "IMDSv2")
require(len(re.findall(r'encrypted\s*=\s*true', t)) == 2, "EBS encryption")
require("prevent_destroy = true" in t and re.search(r'delete_on_termination\s*=\s*false', t), "Persistence")
windows = t.split('resource "aws_instance" "windows"')[1].split('resource "aws_instance" "bastion"')[0]
require("iam_instance_profile" not in windows, "No workload IAM role")
rules = [b for b in blocks if b.startswith('aws_vpc_security_group_egress_rule"')]
require(len(rules) == 2 and all(re.search(r'security_group_id\s*=\s*aws_security_group\.lab\["bastion"\]', b) for b in rules), "Bastion-only egress exceptions")
net = p["network"]
vpc = ipaddress.ip_network(net["vpc"])
subnets = [ipaddress.ip_network(net[k]) for k in ("windows", "bastion", "endpoints", "build", "runner")]
require(all(s.subnet_of(vpc) for s in subnets), "Subnet containment")
require(all(not a.overlaps(b) for i, a in enumerate(subnets) for b in subnets[i+1:]), "Subnet overlap")
require(re.search(r'associate_public_ip_address\s*=\s*false', packer), "Packer private")
require(re.search(r'winrm_use_ssl\s*=\s*true', packer), "WinRM TLS")
require('var.build_approved ? var.source_ami : "ami-00000000000000000"' in packer, "Packer cost gate")
for token in ("configure-aws-credentials", "id-token: write", "terraform apply", "terraform plan", "packer build", "secrets."):
    require(token not in workflow.lower(), "Forbidden workflow command: " + token)
require("contents: read" in workflow and "validate -syntax-only" in workflow, "Offline CI only")
require(not (ROOT / "terraform/backend.tf").exists(), "Remote backend must be inactive")
print("PASS: FREE_ONLY / PLAN_ONLY, private network, encrypted persistent EBS, mock-only validation")
