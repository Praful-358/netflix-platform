# Jenkins one-time setup

Terraform starts Jenkins (port 8080) and SonarQube (port 9000) on one EC2 instance, reachable only from `admin_cidrs`.

1. **Unlock Jenkins.** Shell in with SSM (no SSH port is open):
   `aws ssm start-session --target <instance-id>` then
   `sudo docker exec ci-jenkins-1 cat /var/jenkins_home/secrets/initialAdminPassword`.
   Install the suggested plugins (the image already has the ones this pipeline needs).
2. **SonarQube.** Open port 9000, log in as `admin` / `admin` and change the password.
   Create a token (My Account, Security) and a project with key `netflix`.
3. **Credentials** (Manage Jenkins, Credentials, Global):
   - `sonar-token`: Secret text, the SonarQube token.
   - `gitops-git`: Username with password; the password is a Git token that can push to this repository.
   - `nvd-api-key`: Secret text, a free key from https://nvd.nist.gov/developers/request-an-api-key
     (without it, dependency-check downloads take very long).
4. **Pipeline.** New Item, Multibranch Pipeline, source: this repository; Build Configuration, Script Path: `jenkins/Jenkinsfile`.
   Add a GitHub webhook to `http://<jenkins-ip>:8080/github-webhook/` (your admin IP must be able to reach it, or use polling).
5. Edit the `environment` block in `jenkins/Jenkinsfile`: set `GITOPS_REPO` to your repo URL and `AWS_REGION` / `NAME`
   if you changed the Terraform defaults.

Only the `master` branch pushes images and updates Git; other branches run tests and scans only.
