String questionCountLabel(int count) =>
    count == 1 ? '1 question' : '$count questions';

String chapterCountLabel(int count) =>
    count == 1 ? '1 chapter' : '$count chapters';

String correctAnswerLabel(Set<String> answers) =>
    '${answers.length == 1 ? "Correct answer" : "Correct answers"}: ${answers.join(", ")}';
