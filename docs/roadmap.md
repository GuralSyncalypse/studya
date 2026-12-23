# Studya roadmap

Studya focuses on individual study, offline access, and use without an account. P1 and P2 are proposals with no scheduled release dates.

## P0 — Completed

- [x] Save one unfinished session per question bank, including shuffled choices and user selections.
- [x] Restore exams with their original deadlines and grade expired attempts when reopened.
- [x] Jump to any question using the question navigator.
- [x] Flag questions for review during a session.
- [x] Review every exam question after submission, including choices, correct answers, and explanations.

See [Practice and exams](../README.md#practice-and-exams) for instructions.

## P1 — Next priorities

Start with **exam history**. Saved attempts will provide the data needed to track progress and recommend questions for review.

| Feature | Proposed scope |
| --- | --- |
| Exam history | Save the exam date, elapsed time, score, and counts of correct, incorrect, and unanswered questions. Let users reopen submitted exams by bank after restarting the app. |
| Study statistics | Show accuracy by chapter, session counts, and scores over time. Report mock exams separately from retries. |
| Favorite questions | Bookmark questions across sessions and practice from that list. Existing review flags last for one session. |
| Custom session length | Accept any whole number from 1 to the number of matching questions. Keep the shortcuts for 10, 20, 30, and all questions. |
| Dark mode | Offer light, dark, and system settings. Check contrast for answer feedback, flags, and the countdown. |
| Backup and restore | Export banks, progress, history, and favorites for transfer to another device. Validate files and identify duplicates before import. |
| Reset progress | Let users choose a bank and confirm exactly what will be erased. Keep the bank itself and all other banks intact. |
| Update question banks | Preserve progress for unchanged questions. Preview additions, removals, and answer changes before applying an update. |

### Data considerations for P1

- **Bank identity.** The current progress key includes question content and explanations. Consider a stable bank ID and version, with a migration path for older JSON files and saved progress.
- **Exam history.** Preserve question order, choice order, correct answers, and user selections as they were at submission. Later edits to the bank should leave past results intact.
- **Storage.** Measure load times and storage use with many banks and attempts. Evaluate SQLite with Drift if querying history outgrows SharedPreferences.

## P2 — Longer-term ideas

| Feature | Proposed scope |
| --- | --- |
| Spaced repetition | Schedule reviews based on past answers and show how many questions are due today. |
| Personalized practice | Prioritize frequently missed questions and questions that have not been reviewed recently. Allow filtering by chapter and session length. |
| Flashcards | Show the prompt on the front and the answer and explanation on the back. Let users rate their recall. |
| In-app editor | Add, edit, and delete questions. Validate single and multiple answers and export the bank as JSON. |
| Question images | Support zoomable illustrations packaged with each bank for offline use and transfer between devices. |
| Excel and CSV imports | Provide templates, preview the content, and report errors by row before importing. |
| Study reminders | Let users choose days and times and turn local notifications on or off. |

## Public release checklist

- [x] Set the Android release application ID to `com.guralsyncalypse.studya`.
- [ ] Finalize the iOS bundle identifier before distribution.
- [x] Configure Android release signing with a private key and verify the signed package.
- [ ] Check compatibility when upgrading the Android Gradle Plugin and Kotlin Gradle Plugin.
- [ ] Run `flutter analyze`, `flutter test`, and a release build for each platform. iOS requires macOS and Xcode.
- [ ] Test on physical devices with an empty library, large banks, multiple answers, shuffled choices, interrupted sessions, and expired exams.
- [ ] Verify that upgrades preserve banks and progress. Tag the verified release in Git.
