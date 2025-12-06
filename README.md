
# 🌐 E-Commerce Spring Boot Application — Fully Automated Deployment using Terraform, AWS EC2, AWS RDS (MySQL), Jenkins CI/CD & systemd

## 🧩 1. Full Project Overview (Deep Explanation)

This project demonstrates a **production-level DevOps architecture** where a real Spring Boot E‑Commerce application is deployed using:

- **Terraform** for Infrastructure as Code  
- **AWS EC2** for hosting the application  
- **AWS RDS MySQL** for database  
- **Jenkins CI/CD** for automation  
- **systemd** for process management  
- **GitHub Webhooks** for auto-triggering pipeline  

This README includes end‑to‑end technical explanation covering networking, deployment, CI/CD flow, and cloud system design.

---

# 🏗️ 2. Architecture (Full Enterprise-Level Explanation)

```
Developer → GitHub → Webhook → Jenkins → Build JAR → SCP to EC2 → systemd Restart
                                              |
                                              ▼
                                       AWS Infrastructure (Terraform)
                                              |
        ┌──────────────────────────────┬───────────────────────────────┬──────────────────────────────┐
        │           EC2 (App)         │        RDS MySQL Database     │      Security Groups          │
        │ - Runs Spring Boot jar       │ - Stores product/order data   │ - Protects EC2 & RDS         │
        └──────────────────────────────┴───────────────────────────────┴──────────────────────────────┘
```

### ✔ Why this architecture?

| Component | Purpose | Why Needed |
|----------|---------|------------|
| **Terraform** | Automates AWS Infra | Fast, reproducible, version-controlled |
| **EC2 App Server** | Runs Spring Boot jar | Flexible compute with SSH access |
| **EC2 Jenkins Server** | CI/CD engine | Automates build & deployment |
| **RDS MySQL** | Application database | Managed, scalable, production-ready |
| **systemd** | Runs Spring Boot | Auto-start, restart, logging |
| **Security Groups** | Firewall | Protects DB & EC2 access |
| **VPC & Subnets** | Network isolation | Secure AWS topology |

---

# 🛠️ 3. Terraform — Full Deep Explanation

Terraform provisions the complete AWS infrastructure.

## 3.1 VPC  
A dedicated AWS network allowing isolated deployment.

```
enable_dns_support   = true  
enable_dns_hostnames = true  
```

These allow RDS hostname resolution and EC2 DNS mapping.

---

## 3.2 Public Subnets  
Two public subnets:

- `10.0.1.0/24` → ap-south-1a  
- `10.0.2.0/24` → ap-south-1b  

Public subnets allow EC2 to:

- Receive public IP  
- Access internet (APT, Git, Jenkins install)

---

## 3.3 Internet Gateway + Route Table  
Enables outbound communication:

- Jenkins installation  
- Git clone  
- Application updates  

---

## 3.4 Security Groups — Deep AWS-Level Explanation  

### **EC2 SG**
Allows:
- Port **22** → SSH (deployment from Jenkins)
- Port **8080** → Application access

### **RDS SG**
Allows **only EC2 SG** to access MySQL port **3306**

Meaning:
✔ Application can connect  
❌ Outside world cannot  

This is secure architecture.

---

## 3.5 EC2 Instances

### App EC2 installs via User Data:
- Java 17  
- Git  
- Maven  
- MySQL client  

### Jenkins EC2 installs:
- Java  
- Jenkins  
- Maven  
- Git  

Both are fully automated.

---

## 3.6 RDS MySQL — Deep Explanation  
MySQL engine 8.0 with:

- Automatic backups  
- Storage scaling  
- High availability  

Terraform outputs:
- `rds_endpoint`
- `app_ip`
- `jenkins_ip`

---

# ⚙️ 4. systemd Service — What, Why & How

`systemd` keeps your Spring Boot application always running.

### Why systemd?

| Feature | Benefit |
|--------|---------|
| Auto restart | If crash occurs |
| Runs on boot | No manual start needed |
| Logs | Easy debugging |
| Background process | No SSH session required |

Example:

```
[Unit]
Description=Spring Boot App
After=network.target

[Service]
User=ubuntu
ExecStart=/usr/bin/java -jar /home/ubuntu/app.jar
Restart=always
RestartSec=5

[Install]
WantedBy=multi-user.target
```

---

# 🔄 5. Jenkins CI/CD Pipeline — Deep Internal Explanation

Pipeline executes five major jobs.

## ✔ Stage 1 — Checkout Code  
Fetches latest code from GitHub:

```
git branch: 'master2'
```

---

## ✔ Stage 2 — Build Artifact Using Maven

```
mvn clean package -DskipTests
```

Produces:

```
target/JtSpringProject-0.0.1-SNAPSHOT.jar
```

---

## ✔ Stage 3 — Upload Artifact to EC2  

Uses SSH agent:

```
scp JAR to /home/ubuntu/app.jar
```

---

## ✔ Stage 4 — Restart systemd Service

```
sudo systemctl restart myapp
```

Guarantees:

- Zero downtime deployment  
- Updated version always running  

---

## ✔ Stage 5 — Health Check  
Ensures the app is UP before marking pipeline success.

---

# 🌐 6. GitHub Webhook — Auto Triggering CI/CD

GitHub Webhook URL:

```
http://<JENKINS-IP>:8080/github-webhook/
```

Triggered on:
- Push  
- Commit  
- Pull request  

Leads to:
- Automated CI/CD  
- No manual build required  

---

# 🧪 7. Verification Steps (Commands)

## Check application running:
```
curl http://13.234.239.192:8080/
```

## Check MySQL connectivity:
```
mysql -h <RDS-ENDPOINT> -u appadmin -p
```

## Check logs:
```
journalctl -u myapp -f
```

---

# 📸 8. Screenshots

```
## 📸 Screenshots

### Terraform Code
![Terraform Code](img/1.png)

### Jenkinsfile
![Jenkinsfile](img/ss-jenkinsfile.png)

### Terraform Output
![Terraform Output](img/1.png)

### RDS
![RDS](img/3.png)

### EC2
![EC2](img/4.png)

### Jenkins
![Jenkins](img/5.png)

### Webhook
![Webhook](img/6.png)



```

---

# 🏁 9. Final Conclusion

This project successfully demonstrates:

- Complete AWS Infrastructure using Terraform  
- CI/CD pipeline automation using Jenkins  
- Real Spring Boot application deployment  
- Secure network architecture  
- Automated systemd-based service lifecycle  
- Fully production-ready workflow  

This is a **perfect high-level DevOps portfolio project** for interviews and resumes.

---

