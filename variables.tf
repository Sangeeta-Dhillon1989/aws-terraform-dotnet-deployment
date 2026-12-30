variable "region" {
  type    = string
  default = "ap-south-1"
}

variable "environment" {
  type = string
}

variable "key_name" {
  type    = string
  default = "sangeeta-key"
}

variable "my_ip" {
  type = string
}

variable "instances" {
  type = map(object({
    instance_type = string
    script        = string
  }))

  default = {
    jenkins = {
      instance_type = "t3.small"
      script        = "scripts/jenkins.sh"
    }
    ansible = {
      instance_type = "t3.micro"
      script        = "scripts/ansible.sh"
    }
  }
}

variable "ecr_repos" {
  type    = list(string)
  default = ["dotnet-api"]
}