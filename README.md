# PetCare - Pet Adoption Management System (Phase 4)

This version integrates client-side data processing with the existing Java
Servlet workflows.

## Implemented requirements

1. Searching and filtering the current pet catalog by name, animal, breed,
   gender, status, and age group
2. Calculating live pet summaries from catalog and registered pet records
3. Registering pets and including them in listing, summary, and server search
4. Validating and processing adoption requests against shared pet availability
5. Processing contact form submissions with server-side validation

## Project structure

- `src/main/webapp/` - HTML, CSS and JavaScript frontend
- `src/main/java/com/petcare/servlet/` - Java Servlets
- `src/main/webapp/WEB-INF/web.xml` - web application configuration
- `pom.xml` - Maven WAR configuration

## Servlets

- `RegisterPetServlet` - POST registrations; GET returns registered pet records as JSON
- `AdoptionServlet` - POST
- `ContactServlet` - POST
- `PetSearchServlet` - GET
- `AdoptionMatchServlet` - GET match recommendations from the shared pet store

The Analyze page accepts optional animal, breed, age range, gender, and
location preferences from the adoption form. It ranks available pets using
40/25/15/10/10 point weights respectively and normalizes scores against only
specified preferences with comparable pet data. Recommendations are not a
guarantee of adoption compatibility. Selecting a result fills the existing
adoption form; only a successful adoption request changes pet availability.

Successful registration, adoption, and contact responses display an
8-second inactivity countdown. Mouse, click, keyboard, or scroll activity
resets it; failed submissions remain on their error response without an
automatic redirect.

## Pet listing data and storage

The application loads the existing pet catalog into one in-memory store when
the web application starts. Registrations and adoption status updates use that
same store, so the listing, summaries, adoption choices, and server search see
the same current records. Pet ages are averaged only when valid age data is
available.

This project does not use a database. The pet catalog state, registrations,
adoption requests, and adopted statuses are held in memory and reset when the
PetCare web application or Tomcat restarts. Contact messages are displayed in
the response but are not retained.

## Recommended software

- JDK 21 LTS
- Apache Tomcat 10.1.x
- Maven 3.9+ (optional but recommended)
- VS Code

## Run with Maven

Open a terminal in this project folder:

```text
mvn clean package
```

The generated file will be:

```text
target/PetCare.war
```

Copy `target/PetCare.war` into Tomcat's `webapps` folder.

Start Tomcat with `bin/startup.bat` on Windows.

Open:

```text
http://localhost:8080/PetCare/
```

## Easiest Windows run (no Maven required)

1. Install JDK 21 LTS and Apache Tomcat 10.1.x.
2. Set the Tomcat folder once in Command Prompt, for example:

```bat
set TOMCAT_HOME=C:\apache-tomcat-10.1.48
```

3. Double-click `run-tomcat.bat` (or run it from Command Prompt).
4. Open `http://localhost:8080/PetCare/`.

The batch file compiles the Servlets against Tomcat's Jakarta Servlet API, deploys the web application, starts Tomcat, and opens the website.
It also refreshes `target/PetCare` and `target/PetCare.war` from the same
compiled sources, so these build outputs do not retain an older version.

## Run without Maven

If you already have Tomcat 10.1, copy the complete `src/main/webapp` folder contents and compiled Servlet classes into a Tomcat web application named `PetCare`. The Servlet API is provided by Tomcat.

## Phase 2 demonstration

### GET

From Available Pets, use **Server Search**. It sends:

```text
GET /PetSearchServlet?pet=Buddy
```

### POST

The Register Pet, Adoption and Contact forms send POST requests to their respective Servlets.

The Servlet reads the submitted fields using `request.getParameter(...)` and returns a dynamic HTML response.
