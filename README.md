# PetCare: Pet Adoption Management System
A pet adoption web application built with Java Servlets (Jakarta EE) and a vanilla HTML/CSS/JavaScript frontend. It lets users browse and filter pets, register new pets, submit adoption requests, get match recommendations, and contact the team. It deploys as a WAR on Apache Tomcat 10.1.

## Features
- **Browse and filter pets** by name, animal type, breed, gender, status, and age group
- **Register pets**, with new records appearing in the listing, summaries, and server search
- **Adoption requests** validated server-side against shared pet availability; a successful adoption marks the pet as Adopted
- **Adoption match analysis:** ranks available pets against optional preferences (animal, breed, age range, gender, location)
- **Live summaries** by animal, gender, status, and average age
- **Server-side search** through an HTTP GET servlet
- **Contact form** with server-side validation and HTML-escaped output
- **Duplicate-submission protection** for pet registration via idempotency keys
- Success pages show an 8-second countdown that resets on user activity

### Match scoring
Recommendations use these weights: animal 40, breed 25, age 15, gender 10, location 10. Scores are normalized against only the preferences you specify and the pet data available for comparison. Recommendations are suggestions, not a guarantee of compatibility. Selecting a result fills the adoption form; only a successful adoption request changes availability.

## Tech Stack
- Java 21
- Jakarta Servlet API 6.0 (provided by Tomcat)
- Apache Tomcat 10.1.x
- Maven (WAR packaging)
- HTML5, CSS3, JavaScript (ES6)

## Project Structure
```
petcare/
├── src/main/java/com/petcare/servlet/   # Java servlets and in-memory data store
├── src/main/webapp/                     # HTML pages, CSS, JavaScript
│   └── WEB-INF/web.xml                  # Web application configuration
├── pom.xml                              # Maven WAR configuration
├── build-tomcat.bat                     # Compile, package, and deploy (no Maven needed)
├── run-tomcat.bat                       # Build, then start Tomcat
├── start-tomcat.ps1                     # Starts Tomcat and runs readiness checks
└── runtime-validation-report.md         # Results of local build and runtime checks
```

## Servlets
| Servlet | Method | Purpose |
|---|---|---|
| `RegisterPetServlet` | POST, GET | POST registers a pet; GET returns registered pets as JSON |
| `AdoptionServlet` | POST | Validates and processes adoption requests |
| `ContactServlet` | POST | Validates and displays contact submissions |
| `PetSearchServlet` | GET | Server-side pet search by name |
| `AdoptionMatchServlet` | GET | Returns ranked match recommendations |
| `SummaryServlet` | GET | Renders live pet summary statistics |

## Prerequisites
- JDK 21
- Apache Tomcat 10.1.x
- Maven 3.9+ (optional)

## Getting Started
```bash
git clone https://github.com/<your-username>/petcare-adoption-system.git
cd petcare-adoption-system
```

### Option 1: Maven
```bash
mvn clean package
```
Copy `target/PetCare.war` into Tomcat's `webapps` folder, start Tomcat (`bin/startup.bat` on Windows, `bin/startup.sh` on Linux/macOS), then open:
```
http://localhost:8080/PetCare/
```

### Option 2: Windows without Maven
1. Install JDK 21 and Apache Tomcat 10.1.x.
2. Open `run-tomcat.bat` and update these two lines to match your machine:

   ```bat
   set "JAVA_HOME=C:\Program Files\Java\jdk-21"
   set "CATALINA_HOME=C:\path\to\apache-tomcat-10.1.x"
   ```
3. Run `run-tomcat.bat`.

The script compiles the servlets against Tomcat's Servlet API, builds `target/PetCare` and `target/PetCare.war`, deploys the app, starts Tomcat, verifies it responds, and opens the site in your browser.

## HTTP Demonstration
**GET:** on the Available Pets page, use Server Search, which sends:
```
GET /PetCare/PetSearchServlet?pet=Buddy
```
**POST:** the Register Pet, Adoption, and Contact forms submit to `RegisterPetServlet`, `AdoptionServlet`, and `ContactServlet`. Each servlet reads fields with `request.getParameter(...)` and returns a dynamic HTML response.

## Data Storage
This project does not use a database. The pet catalog (six seed pets), registrations, adoption requests, and adopted statuses are held in one shared in-memory store, so the listing, summaries, adoption options, and search always agree. All data resets when Tomcat or the PetCare application restarts. Contact messages are displayed in the response but not retained.

## Testing
Local build, HTTP, browser, and restart checks are documented in `runtime-validation-report.md`. The repository does not yet include a persistent automated test suite.
- No database; data is lost on restart
- No authentication or user accounts
- Contact messages are not stored
