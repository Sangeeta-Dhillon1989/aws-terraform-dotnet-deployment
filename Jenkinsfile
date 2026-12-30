pipeline {
    agent any

    environment {
        AWS_REGION   = 'ap-south-1'
        ECR_REGISTRY = '514224758866.dkr.ecr.ap-south-1.amazonaws.com'
        ECR_REPO     = 'dev-dotnet-api'
        IMAGE        = "${ECR_REGISTRY}/${ECR_REPO}"
        TAG          = "${BUILD_NUMBER}"
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Build Docker Image') {
            steps {
                sh "docker build -f app/Dockerfile -t ${IMAGE}:${TAG} -t ${IMAGE}:latest ."
            }
        }

        stage('Push to ECR') {
            steps {
                sh """
                    aws ecr get-login-password --region ${AWS_REGION} | \
                    docker login --username AWS --password-stdin ${ECR_REGISTRY}
                    docker push ${IMAGE}:${TAG}
                    docker push ${IMAGE}:latest
                """
            }
        }
    }

    post {
        always {
            sh "docker rmi ${IMAGE}:${TAG} ${IMAGE}:latest || true"
        }
    }
}