# Studya

Studya is an offline quiz app for Android and iOS, built with Flutter and Material 3. Import your own question banks, practice by chapter, and take timed mock exams. No account is required.

The interface is in English. Questions, answer choices, and explanations appear in the language of the imported file.

## Getting started

1. Copy a question bank in JSON format to your device. A fresh installation starts with an empty library.
2. Tap **Import JSON file** and choose the file. Studya checks its contents before adding it to the library.
3. Choose a chapter and select 10, 20, 30, or all questions. You can shuffle questions and answer choices independently. Answer choices stay in the same order throughout the session.
4. Tap **Start practice** for immediate feedback or **Mock exam** for a timed test.

## Practice and exams

### Practice

Tap an answer card to select it. For questions with multiple correct answers, tap again to deselect a choice. Select every correct answer and no incorrect ones to earn one point. Selection order does not matter.

Tap **Check answer** to see the correct answer and explanation. Graded answers are locked. At the end, tap **Retry missed questions** to practice mistakes from that session. On the home screen, **Review mistakes** includes earlier mistakes in the selected chapter. Answering a question correctly removes it from that list.

### Mock exams

Choose a time limit of 1 to 1,440 minutes and tap **Start exam**. Use the arrows to move between questions and change your answers before submitting. The timer keeps running when you switch apps.

Tap **Submit exam** to finish early. Studya grades the exam on submission or when time runs out. Unanswered questions count as incorrect. Tap **Review all questions** to compare your choices with the correct answers and read the explanations. You can also retry missed questions in practice mode.

### Navigation and saved sessions

- Tap the flag to mark a question for review. Tap the grid to open the **Question navigator** and jump to any question.
- Studya saves one unfinished session per bank on your device, including question and choice order, current position, selections, graded answers, and flags. Starting a new session asks for confirmation before replacing an unfinished one.
- Tap **Resume practice** on the home screen to continue a paused session.
- When leaving an exam, choose **Save and exit** or **Discard exam**. Saving preserves the original deadline.
- When you reopen Studya, an unfinished exam for the active bank opens automatically. If the deadline has passed, Studya grades your saved answers immediately. For another bank, switch to it and tap **Resume exam**.

### Question banks

Tap **Switch bank** to open the library, select a bank, or import another JSON file. Studya remembers the active bank and tracks progress separately for each bank using `shared_preferences`.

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

The sample file `assets/bo_de_02.json` contains 240 IoT questions across 18 CLO groups. Question banks are not bundled with the app.

## Development

The project has been tested with Flutter 3.50.3 and Dart 3.14.3. Select a connected device or emulator, then run these commands from the directory containing `pubspec.yaml`.

```powershell
flutter pub get
flutter run
```

On Windows, enable **Developer Mode** in Settings if Flutter reports missing symlink support.

The home screen and Android and iOS icons use `assets/logo_mobile.jpg`. The source is 206 × 206 pixels, so larger icons may appear slightly blurred.

### Checks and builds

```powershell
flutter analyze
flutter test
flutter build apk --debug
```

The debug APK is written to `build/app/outputs/flutter-apk/app-debug.apk`. Building for iOS requires macOS and Xcode.

## Roadmap

See the [Studya roadmap](docs/roadmap.md) for completed features, proposed improvements, and the release checklist.
