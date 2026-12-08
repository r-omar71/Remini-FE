# API contract

The contract between the app and the server lives in the back-end repo, and **that is the only
copy**:

**→ [Remini-BE `docs/API_CONTRACT.md`](https://github.com/mukhaverse/Remini-BE/blob/main/docs/API_CONTRACT.md)**

It lists the endpoints, the JSON for each one, the value lists (reaction labels `positive`,
`neutral`, `negative`, `unknown`; session statuses) and the error codes. With the server
running, the same endpoints can be tried at `http://<server>:8000/docs`.

## In this repo

- The app's tests hold a copy of the contract's JSON examples in `test/fixtures/contract/`,
  and check that the app reads and sends exactly those shapes. When the contract changes,
  update those files in the same PR as the app change.
- To change the contract, agree with the back-end team first; they update the contract, its
  version and its change log ([decision 0005](decisions/0005-connect-app-to-backend.md)).
- Open items for keeping the two repos' docs in step:
  [`docs/CONTRACT_TODO.md`](https://github.com/mukhaverse/Remini-BE/blob/main/docs/CONTRACT_TODO.md)
  in Remini-BE.
