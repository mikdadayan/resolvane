import copy

CONFIG = {
    'account_id': '808291452215', 'region': 'eu-north-1',
    'backend': {'cluster_name': 'testing', 'service_name': 'backend', 'task_family': 'backend', 'container_name': 'backend'},
    'backend_subnet_ids': ['subnet-abc', 'subnet-def'],
    'backend_security_group_ids': ['sg-abc'],
    'backend_repository_url': '808291452215.dkr.ecr.eu-north-1.amazonaws.com/resolvane/backend',
    'frontend': {'bucket_name': 'testing-assets', 'public_url': 'https://example.cloudfront.net'},
}


def config():
    return copy.deepcopy(CONFIG)
