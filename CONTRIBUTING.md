# Contributing to Clipora

Thank you for your interest in contributing to Clipora!

## Development Setup

1. Clone the repository:
   ```bash
   git clone https://github.com/amirlogs/clipora.git
   cd clipora
   ```

2. Run the test suite:
   ```bash
   node --test tests/*.test.js
   ```

3. Run Clipora in foreground debugging mode:
   ```bash
   ./bin/clipora --daemon
   ```

## Guidelines

- All pull requests must pass the test suite (`make test` or `node --test tests/*.test.js`).
- Scripts should be verified with `bash -n <script>`.
- Keep changes focused and descriptive.
- For large architectural proposals or UI changes, please open an issue first to discuss.
