pipeline {
    agent any
    tools {
        maven 'maven-3.8.6'
    }
    stages {
        stage('Checkout git') {
            steps {
               git branch: 'main', url: 'https://github.com/manchido/devsecops-pipeline.git'
            }
        }

        stage ('Build & JUnit Test') {
            steps {
                sh 'mvn install'
            }
            post {
               success {
                    junit 'target/surefire-reports/**/*.xml'
                }
            }
        }
        stage('SonarQube Analysis'){
            steps{
                withSonarQubeEnv('SonarQube-server') {
                        sh 'mvn clean verify org.sonarsource.scanner.maven:sonar-maven-plugin:5.9.0.7382:sonar \
                        -Dsonar.projectKey=devsecops-project-key \
                        -Dsonar.host.url=$SONAR_HOST_URL \
                        -Dsonar.login=$SONAR_AUTH_TOKEN'
                }
            }
        }
        stage("Quality Gate") {
            steps {
              timeout(time: 1, unit: 'HOURS') {
                waitForQualityGate abortPipeline: true
              }
            }
        }

        stage('Docker  Build') {
            steps {
      	        sh 'docker build -t chidoziemelvin/sprint-boot-app:v1.$BUILD_ID .'
                sh 'docker image tag chidoziemelvin/sprint-boot-app:v1.$BUILD_ID chidoziemelvin/sprint-boot-app:latest'
            }
        }
        stage('Image Scan') {
            steps {
                // --exit-code 1 makes Trivy fail the stage when HIGH or CRITICAL vulnerabilities are found
      	        sh 'trivy image --exit-code 1 --severity HIGH,CRITICAL --format template --template "@templates/html.tpl" -o report.html chidoziemelvin/sprint-boot-app:latest'
            }
        }
        stage('Upload Scan report to AWS S3') {
              steps {
                  sh 'aws s3 cp report.html s3://chidoziemelvin-devsecops-reports/'
              }
         }
        stage('Docker  Push') {
            steps {
                withVault(configuration: [skipSslVerification: true, timeout: 60, vaultCredentialId: 'vault-cred', vaultUrl: 'http://127.0.0.1:8200'], vaultSecrets: [[path: 'secrets/creds/docker', secretValues: [[vaultKey: 'username'], [vaultKey: 'password']]]]) {
                    // set +x stops Jenkins from printing the command, which would expose the password in the log
                    sh '''set +x
                    echo "$password" | docker login -u "$username" --password-stdin'''
                    sh 'docker push chidoziemelvin/sprint-boot-app:v1.$BUILD_ID'
                    sh 'docker push chidoziemelvin/sprint-boot-app:latest'
                    sh 'docker rmi chidoziemelvin/sprint-boot-app:v1.$BUILD_ID chidoziemelvin/sprint-boot-app:latest'
                }
            }
        }
        stage('Deploy to k8s') {
            steps {
                script{
                    kubernetesDeploy configs: 'spring-boot-deployment.yaml', kubeconfigId: 'kubernetes'
                }
            }
        }


    }
    post{
        always{
            sendSlackNotifcation()
            }
        }
}

def sendSlackNotifcation()
{
    if ( currentBuild.currentResult == "SUCCESS" ) {
        buildSummary = "Job_name: ${env.JOB_NAME}\n Build_id: ${env.BUILD_ID} \n Status: *SUCCESS*\n Build_url: ${BUILD_URL}\n Job_url: ${JOB_URL} \n"
        slackSend( channel: "#devops", token: 'slack-token', color: 'good', message: "${buildSummary}")
    }
    else {
        buildSummary = "Job_name: ${env.JOB_NAME}\n Build_id: ${env.BUILD_ID} \n Status: *FAILURE*\n Build_url: ${BUILD_URL}\n Job_url: ${JOB_URL}\n  \n "
        slackSend( channel: "#devops", token: 'slack-token', color : "danger", message: "${buildSummary}")
    }
}


