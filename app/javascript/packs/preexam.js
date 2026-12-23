require("../materials/code_link")
require("../materials/step_trace")

function initializePreexam() {

  const form = document.getElementById("preexam-answer-form");
  if (!form) return;

  const blanks = Array.from(
    form.querySelectorAll("[data-preexam-blank]")
  );

  const submitButton =
    document.getElementById("preexam-submit");

  const progress =
    document.getElementById("preexam-progress");

  function updateProgress() {

    const answered = blanks.filter(function(blank) {

      return blank.querySelector(
        'input[type="radio"]:checked'
      );

    }).length;

    progress.textContent =
      `回答済み：${answered} / ${blanks.length}`;

    submitButton.disabled =
      answered !== blanks.length;

  }

  form.addEventListener("change", updateProgress);

  window.addEventListener("pageshow", updateProgress);

  updateProgress();

}

document.addEventListener(
  "DOMContentLoaded",
  initializePreexam
);