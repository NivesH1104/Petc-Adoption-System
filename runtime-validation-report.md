# Runtime Validation Report

**Generated:** 2026-10-22  
**Target:** `C:\Users\Admin\OneDrive\Desktop\Pet Care`

## Summary

| Step | Status | Exit Code | Details |
|---|---|---:|---|
| Build and deployment | PASS | 0 | The existing `build-tomcat.bat` compiled 7 Java sources with Java 21 and deployed the canonical project. |
| Start Care | PASS | 0 | `start-petcare.bat` compiled, deployed, gracefully restarted the configured Tomcat, and passed HTTP readiness checks. |
| HTTP integration checks | PASS | 0 | 14 API assertions passed for registration, idempotency, validation, adoption, status/search synchronization, and contact handling. |
| Browser checks | PASS | 0 | Listing filters, combined filters, no-match state, summaries, adoption options, and registration/adoption form flows were exercised in a browser. |
| Restart behavior | PASS | 0 | After restart, the catalog returned to its six seed records, Buddy was Available, and temporary registrations were absent. |
| Repository test runner | NOT RUN | N/A | No VS Code tests were discovered; `src\test`, `tests`, and `e2e` directories are absent. Maven is not available on PATH. |

**Overall:** PASS for the exercised local build, HTTP, browser, and restart flows. This is not a substitute for a persistent automated regression suite.

## Test Evidence

- Build command: `C:\Users\Admin\OneDrive\Desktop\start-petcare.bat` (calls `build-tomcat.bat` and the configured Tomcat startup script).
- Deployment target: `C:\Users\Admin\Downloads\apache-tomcat-10.1.60-windows-x64\apache-tomcat-10.1.60\webapps\PetCare`.
- Application URL: `http://localhost:8080/PetCare/`.
- The home, listing, registration, adoption, and contact pages returned HTTP 200 after restart.
- Source and deployed SHA-256 hashes matched for `pets.html`, `js\script.js`, `WEB-INF\web.xml`, `PetDataStore.class`, and `AdoptionServlet.class`.
- The final startup log recorded successful deployment of `PetCare` and Tomcat startup; no error was reported in the final startup tail.
- The final catalog API check returned six records, zero registered-only records, Buddy as Available, and no temporary test records.

## Scenarios Exercised

- Initial catalog and summary values derived from current pet records.
- Pet registration accepted; the record appeared in the full catalog and server search.
- Repeated submission with the same idempotency key did not add another record; reusing the key with changed data returned HTTP 409.
- Invalid registration was rejected with HTTP 400 and did not add a record.
- Available pet adoption changed the shared pet status to Adopted; the pet disappeared from available search and was excluded from the available-pet selector.
- A second adoption of an already-adopted pet was rejected with HTTP 409.
- Invalid adoption input was rejected with HTTP 400.
- Invalid contact input was rejected; a valid contact response escaped user-provided HTML/script text.
- Browser registration and adoption forms completed successfully with isolated local test records.
- Browser filtering was exercised individually and in combination; no-match results displayed the empty state.
- Summary counts and adopted status were checked before restart; temporary in-memory data was confirmed reset after restart.

## Environment and Limitations

- Java 21 and Apache Tomcat 10.1.60 were available and used.
- Docker, Node.js, npm, npx, and Maven were not available on PATH. Browser validation was run using the provided browser tooling; no local Playwright installation or Maven test run was possible.
- Pet records, registration idempotency keys, adoption request history, and adoption status updates are held in memory. They reset on Tomcat restart.
- Contact responses are returned safely but messages are not retained.
- No authentication system is present, so authentication-failure scenarios do not apply.
- No persistent automated test suite was present or added; the API and browser checks were executed locally against the running application.
