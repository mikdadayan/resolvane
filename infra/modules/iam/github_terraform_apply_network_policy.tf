# Explicit networking APIs only. Scope is the account/Region and resource types,
# not a specific VPC: imported resources do not have consistent ownership tags.
# Review this account-wide networking scope before applying this policy.
resource "aws_iam_role_policy" "github_terraform_apply_network" {
  name = "ManageTestingTerraformNetwork"
  role = aws_iam_role.github_terraform_apply.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "ManageRegionalNetworkResources"
      Effect = "Allow"
      Action = [
        "ec2:CreateVpc",
        "ec2:DeleteVpc",
        "ec2:ModifyVpcAttribute",
        "ec2:ModifyVpcTenancy",
        "ec2:CreateSubnet",
        "ec2:DeleteSubnet",
        "ec2:ModifySubnetAttribute",
        "ec2:CreateRouteTable",
        "ec2:DeleteRouteTable",
        "ec2:AssociateRouteTable",
        "ec2:DisassociateRouteTable",
        "ec2:ReplaceRouteTableAssociation",
        "ec2:CreateRoute",
        "ec2:DeleteRoute",
        "ec2:ReplaceRoute",
        "ec2:CreateInternetGateway",
        "ec2:DeleteInternetGateway",
        "ec2:AttachInternetGateway",
        "ec2:DetachInternetGateway",
        "ec2:AllocateAddress",
        "ec2:ReleaseAddress",
        "ec2:CreateNatGateway",
        "ec2:DeleteNatGateway",
        "ec2:CreateVpcEndpoint",
        "ec2:DeleteVpcEndpoints",
        "ec2:ModifyVpcEndpoint",
        "ec2:CreateSecurityGroup",
        "ec2:DeleteSecurityGroup",
        "ec2:AuthorizeSecurityGroupIngress",
        "ec2:AuthorizeSecurityGroupEgress",
        "ec2:RevokeSecurityGroupIngress",
        "ec2:RevokeSecurityGroupEgress",
        "ec2:ModifySecurityGroupRules",
        "ec2:UpdateSecurityGroupRuleDescriptionsIngress",
        "ec2:UpdateSecurityGroupRuleDescriptionsEgress",
        "ec2:CreateTags",
        "ec2:DeleteTags",
      ]
      Resource = [
        for resource_type in [
          "vpc",
          "subnet",
          "route-table",
          "internet-gateway",
          "elastic-ip",
          "natgateway",
          "vpc-endpoint",
          "security-group",
          "security-group-rule",
        ] : "arn:aws:ec2:${var.region}:${var.account_id}:${resource_type}/*"
      ]
      Condition = {
        StringEquals = {
          "aws:RequestedRegion" = var.region
        }
      }
    }]
  })
}
