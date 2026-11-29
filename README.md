# Mentis AI

### Intelligent Research & Knowledge Workspace

Mentis AI is a Flutter-based Android application designed to bring AI-powered research, document understanding, knowledge organization, and adaptive learning into one workspace.

It combines multi-provider AI interactions with PDF research tools, a searchable knowledge library, and learning workflows.

## Core Features

| Module | Description |
|---|---|
| Home | Dashboard, recent activity, and quick actions |
| Workspace | AI interactions with supported providers, custom modes, and searchable history |
| Research | PDF import and document-based question answering |
| Document Workspace | Summaries, page-aware references, passage retrieval, key concepts, and question generation |
| Library | Searchable documents, notes, insights, concepts, and findings |
| Learn | AI-generated questions, practice sessions, spaced repetition, and alternative explanations |
| Settings | Provider configuration, model selection, API key management, themes, and data management |

## Document Research Architecture

Mentis AI currently uses a local-first document research pipeline:

1. PDF text is extracted on the device, page by page.
2. Relevant passages are retrieved using BM25 keyword ranking.
3. Selected passages are provided to the user's configured AI provider.
4. The model is instructed to distinguish evidence from interpretation and reference retrieved passages.
5. Source references are displayed with page information so users can inspect the retrieved text.

**Technical note:** The current retrieval implementation is lexical BM25 search. It does not yet use vector embeddings or semantic retrieval. Mentis AI is an evolving research workspace, not a production-grade RAG platform.

## Technology Stack

- Flutter and Dart
- Riverpod for state management
- GoRouter for navigation
- Dio for HTTP communication
- PDF text extraction and document processing
- BM25 keyword retrieval
- AI provider integrations

## Project Structure

```text
lib/
  core/
  data/
    models/
    services/
  providers/
  features/
    home/
    workspace/
    research/
    library/
    learn/
    documents/
    knowledge/
    settings/
    chat/
    history/
    modes/

assets/
android/
test/
```

## Getting Started

### Requirements

- Flutter SDK
- Dart SDK (included with Flutter)
- Android Studio or Android SDK
- JDK 21, according to the project's Android build configuration

### Setup

Clone the repository:

```bash
git clone https://github.com/maysalibi/mentis-ai.git
cd mentis-ai
```

Install dependencies:

```bash
flutter pub get
```

Run static analysis:

```bash
flutter analyze
```

Run tests:

```bash
flutter test
```

Build a debug APK:

```bash
flutter build apk --debug
```

The APK is generated at:

```text
build/app/outputs/flutter-apk/app-debug.apk
```

## AI Provider Configuration

Users configure their supported AI provider and API key from the application's Settings screen.

API keys are user-provided credentials. Never commit real API keys, tokens, passwords, or private configuration files to the repository.

## Verification Status

The following checks have been performed on the development project:

- Flutter static analysis: 0 errors; informational lint warnings remain.
- Automated tests: 15 tests passed.

The Android debug APK build and on-device behaviour should be verified separately before describing the application as fully validated.

## Current Limitations

- The application is currently local-first; it does not include a multi-user backend.
- Document retrieval uses BM25 keyword ranking, not vector embeddings or semantic search.
- Scanned PDFs requiring OCR are not currently supported.
- PDF extraction may be imperfect for complex tables, equations, and multi-column layouts.
- Page references use PDF page indices rather than printed page numbers.
- AI-generated summaries and questions depend on the selected provider and model.
- Retrieved document passages and other requested AI inputs are sent to the user's configured provider.
- This version should be considered an evolving MVP rather than a production-ready multi-user platform.

## Contributors

- **Mays Alibi** — Co-Developer
- **Yosra Elkamel** — Co-Developer

See [AUTHORS.md](AUTHORS.md) for contributor information.

## Contributing

Contributions and improvements are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) before submitting changes.

## License

No license has been added yet. All rights are reserved unless a license is explicitly provided.
