resource "aws_ecs_task_definition" "backend" {
  family                   = var.task_family
  execution_role_arn       = var.execution_role_arn
  network_mode             = "awsvpc"
  requires_compatibilities = ["FARGATE"]
  cpu                      = "512"
  memory                   = "1024"

  runtime_platform {
    cpu_architecture        = "X86_64"
    operating_system_family = "LINUX"
  }

  container_definitions = jsonencode([
    {
      name      = "backend"
      image     = var.backend_image
      cpu       = 0
      essential = true

      portMappings = [
        {
          containerPort = 3000
          hostPort      = 3000
          protocol      = "tcp"
          name          = "backend-http"
          appProtocol   = "http"
        }
      ]

      environment = var.backend_environment
      mountPoints = []
      volumesFrom = []

      secrets = [
        {
          name      = "BETTER_AUTH_SECRET"
          valueFrom = "${var.backend_secret_arn}:BETTER_AUTH_SECRET::"
        },
        {
          name      = "DATABASE_URL"
          valueFrom = "${var.backend_secret_arn}:DATABASE_URL::"
        },
        {
          name      = "GROQ_API_KEY"
          valueFrom = "${var.backend_secret_arn}:GROQ_API_KEY::"
        },
        {
          name      = "RESEND_API_KEY"
          valueFrom = "${var.backend_secret_arn}:RESEND_API_KEY::"
        },
        {
          name      = "RESEND_WEBHOOK_SECRET"
          valueFrom = "${var.backend_secret_arn}:RESEND_WEBHOOK_SECRET::"
        }
      ]

      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = var.backend_log_group_name
          "awslogs-region"        = var.aws_region
          "awslogs-stream-prefix" = "ecs"
        }
        secretOptions = []
      }

      healthCheck = {
        command = [
          "CMD-SHELL",
          "node -e \"fetch('http://127.0.0.1:3000/health').then(r=>process.exit(r.ok?0:1)).catch(()=>process.exit(1))\""
        ]
        interval    = 30
        timeout     = 5
        retries     = 3
        startPeriod = 60
      }

      systemControls = []
    }
  ])

  # During import, block replacement/deregistration of this known revision.
  # Release workflows create and deploy subsequent revisions independently.
  lifecycle {
    prevent_destroy = true
  }
}
