# Studya

**Practice with your own questions, offline.** Studya turns a JSON question bank into chapter quizzes and timed mock exams. It saves progress on your device, so you can pick up where you left off without an account.

[Releases](https://github.com/GuralSyncalypse/studya/releases) · [Quick start](#quick-start) · [JSON example](#json-format) · [Build from source](#build-from-source) · [Roadmap](docs/roadmap.md)

## Get Studya

| Platform | How to install |
| --- | --- |
| Android | Open [GitHub Releases](https://github.com/GuralSyncalypse/studya/releases) and look for an `.apk` under **Assets**. If available, download it to your device and open it to install. Otherwise, [build from source](#build-from-source). |
| iOS | [Build from source](#build-from-source) on a Mac with Flutter and Xcode. |

## Quick start

**The library starts empty.** Studya has an English interface and displays imported questions, choices, and explanations in their original language.

1. Save the [two-question example](#json-format) as `practice.json` on your device, or use your own question bank.
2. Open Studya, tap **Import JSON file**, and select the file. Studya checks the format before adding it to your library.
3. Choose a chapter and a session length of 10, 20, 30, or all questions. You can shuffle questions and answer choices independently.
4. Tap **Start practice** for feedback after each question or **Mock exam** for a timed test.

## Practice and exams

| | Practice | Mock exam |
| --- | --- | --- |
| Feedback | After you tap **Check answer** | After submission or timeout |
| Change an answer | Until you check it | Until you submit or time runs out |
| Time limit | None | 1 to 1,440 minutes |
| Review | Retry missed questions | Review the entire exam or retry mistakes |

**Scoring.** Each question is worth one point. For multiple answers, select all correct choices and no others, in any order. Tap a selected choice again to deselect it. Unanswered exam questions count as incorrect.

**Review.** Tap **Review all questions** after an exam to compare your choices with the correct answers and explanations. **Retry missed questions** repeats mistakes from the session you just finished. **Review mistakes** on the home screen includes earlier mistakes in the selected chapter. Answering correctly removes a question from that list.

### Navigation and saved sessions

- Tap the flag to mark a question for review. Tap the grid to open the **Question navigator** and jump to any question.
- Studya saves one unfinished session per bank on your device, including question and choice order, current position, selections, graded answers, and flags. Starting a new session asks for confirmation before replacing an unfinished one.
- Tap **Resume practice** on the home screen to continue a paused session.
- Tap **Submit exam** to finish early. When leaving without submitting, choose **Save and exit** or **Discard exam**. **The timer keeps running while you are away.**
- When you reopen Studya, an unfinished exam for the active bank opens automatically. If the deadline has passed, Studya grades your saved answers immediately. For another bank, switch to it and tap **Resume exam**.

### Question banks and local data

Tap **Switch bank** to select a bank or import another file. Studya remembers the active bank and stores each bank’s progress separately on your device. Keep a copy of your original JSON files.

Importing identical question content does not create a duplicate. Removing a bank requires confirmation. Importing the same content again restores your progress. Editing a question, answer, or explanation can change the bank identifier and start a separate progress record.

## JSON format

Save the following example as a UTF-8 JSON file to try both question types.

```json
{
  "version": 1,
  "title": "Basic arithmetic",
  "questions": [
    {
      "id": 1,
      "chapter": "Numbers",
      "text": "Which number is even?",
      "options": { "A": "1", "B": "2", "C": "3", "D": "5" },
      "answer": "B",
      "explanation": "Two is divisible by two."
    },
    {
      "id": 2,
      "chapter": "Numbers",
      "text": "Which numbers are odd?",
      "options": { "A": "1", "B": "2", "C": "3", "D": "4" },
      "answer": ["A", "C"],
      "explanation": "One and three leave a remainder of one when divided by two."
    }
  ]
}
```

- Use version 1, a nonempty title, and at least one question.
- Give each question a unique positive integer ID, a chapter, a prompt, and four nonempty choices labeled A–D.
- Set `answer` to one letter or a nonempty array of distinct letters. Both formats can appear in the same bank.
- Include `explanation` as a string. Use an empty string if no explanation is available.

## Build from source

Studya uses Flutter and Material 3. The project has been tested with Flutter 3.50.3 and Dart 3.14.3. Connect a device or start an emulator, then run the following commands.

```sh
git clone https://github.com/GuralSyncalypse/studya.git
cd studya
flutter pub get
flutter run
```

On Windows, enable **Developer Mode** in Settings if Flutter reports missing symlink support.

### Android builds

| Build | Command | Output |
| --- | --- | --- |
| Debug | `flutter build apk --debug` | `build/app/outputs/flutter-apk/app-debug.apk` |
| Release | `flutter build apk --release` | `build/app/outputs/flutter-apk/app-release.apk` |

The release package (`com.guralsyncalypse.studya`) and debug package (`com.guralsyncalypse.studya.debug`) install separately. Keep the old `com.example.studya` app installed if you need its question banks or progress. The new app has separate storage and does not migrate this data automatically.

Release builds require a private PKCS12 keystore. Copy [key.properties.example](android/key.properties.example) to `android/key.properties` and fill in the keystore path and alias. Set both password fields to the keystore password. Use forward slashes on Windows. Relative paths start in `android/`. Debug builds work without this file.

Keep the keystore outside the repository and back up both files securely. Use the same signing key for subsequent APK updates. See the [release checklist](docs/roadmap.md#public-release-checklist).

### Verification

```sh
flutter analyze
flutter test
```

Some tests currently require a local question bank that is missing from a fresh clone. To check the question bank example independently, run `flutter test test/widget_test.dart --plain-name "README example"`.

## License

Copyright (c) 2026 GuralSyncalypse

Studya is licensed under the [GNU General Public License, version 3](LICENSE) (`GPL-3.0-only`).

## Feedback

[Report a bug or suggest a feature](https://github.com/GuralSyncalypse/studya/issues). For bugs, include the app version, device model, OS version, and steps to reproduce the problem. For import errors, share a small JSON example with any private content removed.
