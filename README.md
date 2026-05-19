ChatNow - Real-Time Chat Application

Overview
 
   ChatNow is a full-stack real-time chat application built using modern web technologies. It enables users to communicate instantly with a secure and scalable system.

Features:

  - Real-time messaging using Socket.io
  - Secure authentication with JWT
  - User profile management
  - Online/offline user status
  - Responsive UI with modern design
  - Scalable backend architecture

 Tech Stack:

 Frontend:
   - React.js
   - CSS
   - Zustand

 Backend:
   - Node.js
   - Express.js
   - Socket.io

 Database:
   - MongoDB

 DevOps & Tools
   - Docker
   - Nginx
   - Kubernetes
   - CI/CD Using Github-Action
 

 Project Architecture
  Client Browser
       │
       ▼
    Nginx
       │
 ┌─────────────┐
 │             │
 ▼             ▼
Frontend     Backend
(React)     (Node.js)
                  │
                  ▼
              MongoDB

  
Architecture Flow
   Frontend communicates with backend using REST APIs and Socket.io
   Backend manages authentication, messaging, and business logic
   MongoDB stores user and message data
   Socket.io enables bidirectional real-time communication
   Kubernetes orchestrates all containers
   GitHub Actions automates CI/CD pipeline

Folder Structure:
    ChatNow/
│
├── frontend/
├── backend/
├── nginx/
├── k8s/
├── .github/workflows/
├── docker-compose.yml
└── README.md

Setup Instructions:
  git clone https://github.com/Ram-agarwal/ChatNow.git
  cd ChatNow

Setup Environment Variables
 
 - - - Create .env file :

MONGODB_URI=mongodb://mongoadmin:secret@mongodb:27017/dbname?authSource=admin
JWT_SECRET=HB8Z+B8lmclJse0DZbjlmoWvnYQvw6jBNdg6VvIlU0k=
PORT=5001

Run Project Using Docker
       Build & Start Containers: docker-compose up -d --build

Check Running Containers: docker ps
Stop Containers: docker-compose down

Access Application
        Service	URL
        Frontend	http://localhost
Backend API	http://localhost:5001
Docker Commands
    - - -  Build Images
    - - -  docker-compose build
    - - -  View Logs
    - - -  docker-compose logs -f
    - - -  Restart Services
    - - -  docker-compose restart
Check Docker Compose Config: docker compose config
Container Health Check: docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"



Kubernetes Deployment

Namespace used: chatnow

Kubernetes Commands:
    - -  Create Namespace: kubectl create namespace chatnow

 Apply All Kubernetes Files:  kubectl apply -f k8s/ -n chatnow

 Get All Resources:  kubectl get all -n chatnow


CI/CD Pipeline

GitHub Actions pipeline automatically performs:

OWASP dependency scanning
Docker image build
Kubernetes deployment
Automated workflow execution on push

Pipeline stages:  
             - - - Code Push
                      ↓
                  OWASP Scan
                      ↓
                 Docker Build
                      ↓
              Deploy to Kubernetes

              
1. Login Page:

         <img width="1246" height="573" alt="image" src="https://github.com/user-attachments/assets/c5cf5248-fbac-4de8-8501-8c8a684adbcf" />

 


