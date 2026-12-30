# AWS Terraform .NET Deployment

End-to-end DevOps project that provisions AWS infrastructure with Terraform,
builds a .NET 8 Web API into a Docker image with Jenkins, stores the image in
Amazon ECR, and deploys it as a container using Ansible.

## Architecture

```
GitHub
  |
  v
Jenkins (EC2)  -- docker build -->  Amazon ECR
                                        |
                                        v
                              Ansible (EC2) -- docker pull/run --> .NET API container :8080
```

## Tech Stack

| Layer | Tool |
| --- | --- |
| Infrastructure as Code | Terraform (S3 remote state + DynamoDB locking) |
| Cloud | AWS EC2, ECR, IAM, Security Groups (ap-south-1) |
| CI | Jenkins (declarative pipeline) |
| Container | Docker (multi-stage build) |
| CD / Configuration | Ansible |
| Application | ASP.NET Core 8 Web API |

## Repository Structure

```
.
|-- main.tf                  # EC2 instances (Jenkins, Ansible)
|-- ecr.tf                   # ECR repositories
|-- iam.tf                   # IAM role + least-privilege ECR policy
|-- variables.tf
|-- environments/dev/        # Environment-specific tfvars
|-- scripts/
|   |-- jenkins.sh           # Jenkins + Docker + AWS CLI user data
|   `-- ansible.sh           # Ansible user data
|-- app/                     # .NET 8 Web API + Dockerfile
|-- ansible/
|   |-- inventory.ini
|   `-- deploy.yml           # Installs Docker, pulls image, runs container
|-- Jenkinsfile              # Checkout -> Build -> Push to ECR
`-- nuget.config
```

## Security Highlights

- No AWS access keys anywhere. Both EC2 instances use an IAM instance profile.
- The IAM policy is scoped to a single ECR repository (push/pull only),
  following least-privilege. Even `ecr:ListImages` is denied.
- Secrets and state files are excluded via `.gitignore`; the SSH key never
  enters the repository.
- The container runs as a non-root user (`$APP_UID`).

## How It Works

### 1. Provision infrastructure
```bash
terraform init
terraform plan  -var-file=environments/dev/terraform.tfvars
terraform apply -var-file=environments/dev/terraform.tfvars
```

### 2. Build and push the image (Jenkins)
The Jenkins pipeline checks out this repo, builds the image with a
build-number tag plus `latest`, logs in to ECR using the instance IAM role,
and pushes both tags. The local image is removed after every build.

### 3. Deploy with Ansible
```bash
cd ansible
ansible-playbook -i inventory.ini deploy.yml
```
The playbook installs Docker and AWS CLI if missing, logs in to ECR via the
IAM role, pulls the latest image, replaces the old container, and runs the
new one with `--restart unless-stopped` on port 8080.

### 4. Verify
```
http://<ansible-server-ip>:8080/weatherforecast
```

## Lessons Learned

- Installing Jenkins via apt auto-starts the service, so adding the `jenkins`
  user to the `docker` group needs a service **restart**, not start.
- Changing EC2 user data stop/starts the instance and changes its public IP.
  Elastic IPs would fix this.
- A `.dockerignore` and copying the `.csproj` before the source keeps Docker
  layer caching effective for `dotnet restore`.

## Teardown
```bash
terraform destroy -var-file=environments/dev/terraform.tfvars
```