# API contract examples

Copies of the JSON examples in the backend's API contract, **version 0.1.1**:
`docs/API_CONTRACT.md` in the Remini-BE repo
(<https://github.com/mukhaverse/Remini-BE/blob/main/docs/API_CONTRACT.md>, commit `550eb53`).
Each file is one block under a `<!-- model: ... -->` comment, copied as is.

| File | Contract model | Endpoint |
| --- | --- | --- |
| `error_response.json` | `ErrorResponse` | any error |
| `error_response_validation.json` | `ErrorResponse` | a `validation_error` |
| `health_response.json` | `HealthResponse` | `GET /health` |
| `patient_out.json` | `PatientOut` | `GET /patients/{patient_id}` |
| `session_photos_out.json` | `SessionPhotosOut` | `GET /patients/{patient_id}/session-photos` |
| `session_create.json` | `SessionCreate` | `POST /sessions` (request body) |
| `session_created.json` | `SessionCreated` | `POST /sessions` (response) |
| `session_list_out.json` | `SessionListOut` | `GET /patients/{patient_id}/sessions` |
| `session_detail.json` | `SessionDetail` | `GET /sessions/{session_id}` |

The contract is the only source of truth. `test/contract/contract_test.dart` checks that the
app reads every example, that `SessionRecord.toJson()` sends exactly the `SessionCreate`
keys, and that `MockPatientApi` answers in the same shapes. When the contract changes,
copy the new examples here (don't edit them by hand) and update the version above.
