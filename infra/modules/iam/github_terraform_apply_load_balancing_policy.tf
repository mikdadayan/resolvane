resource "aws_iam_role_policy" "github_terraform_apply_load_balancing" {
  name = "ManageTestingTerraformLoadBalancing"
  role = aws_iam_role.github_terraform_apply.name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Sid    = "ManageNamedTestingLoadBalancingResources"
      Effect = "Allow"
      Action = [
        "elasticloadbalancing:CreateLoadBalancer",
        "elasticloadbalancing:DeleteLoadBalancer",
        "elasticloadbalancing:ModifyLoadBalancerAttributes",
        "elasticloadbalancing:SetIpAddressType",
        "elasticloadbalancing:SetSecurityGroups",
        "elasticloadbalancing:SetSubnets",
        "elasticloadbalancing:CreateTargetGroup",
        "elasticloadbalancing:DeleteTargetGroup",
        "elasticloadbalancing:ModifyTargetGroup",
        "elasticloadbalancing:ModifyTargetGroupAttributes",
        "elasticloadbalancing:CreateListener",
        "elasticloadbalancing:DeleteListener",
        "elasticloadbalancing:ModifyListener",
        "elasticloadbalancing:ModifyListenerAttributes",
        "elasticloadbalancing:AddTags",
        "elasticloadbalancing:RemoveTags",
      ]
      # AWS-generated suffixes are unknown until creation; names remain scoped.
      Resource = [
        "arn:aws:elasticloadbalancing:${var.region}:${var.account_id}:loadbalancer/app/${var.backend_alb_name}/*",
        "arn:aws:elasticloadbalancing:${var.region}:${var.account_id}:listener/app/${var.backend_alb_name}/*/*",
        "arn:aws:elasticloadbalancing:${var.region}:${var.account_id}:targetgroup/${var.backend_target_group_name}/*",
      ]
      Condition = {
        StringEquals = { "aws:RequestedRegion" = var.region }
      }
    }]
  })
}
