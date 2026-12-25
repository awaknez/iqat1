require("../materials/code_link")
require("../materials/step_trace")

function initializePreexam() {

  const form = document.getElementById("preexam-answer-form");
  if (!form) return;

  const practice = form.querySelector("[data-preexam-pages]");
  if (practice && initializePracticePages(form, practice)) return;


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

// P-5-01F: ページを隠すだけで、全回答フィールドをDOMに保持する。
// inputをdisabledにしないため、最後のPOSTは従来と同じresponsesを送信する。
function initializePracticePages(form, root) {
  const pages = Array.from(root.querySelectorAll("[data-preexam-page]"));
  const navigation = root.querySelector("[data-preexam-navigation]");
  const jumps = Array.from(root.querySelectorAll("[data-preexam-page-jump]"));
  const position = root.querySelector("[data-preexam-page-position]");
  const localProgress = root.querySelector("[data-preexam-current-progress]");
  const intro = root.querySelector("[data-preexam-intro]");
  const previous = root.querySelector("[data-preexam-previous]");
  const next = root.querySelector("[data-preexam-next]");
  const submit = root.querySelector("#preexam-submit");
  const progress = root.querySelector("#preexam-progress");

  if (pages.length < 2 || jumps.length !== pages.length ||
      !navigation || !position || !localProgress || !previous ||
      !next || !submit || !progress) return false;

  const pageBlanks = pages.map(function(page) {
    return Array.from(page.querySelectorAll("[data-preexam-blank]"));
  });
  if (pageBlanks.some(function(blanks) { return blanks.length === 0; })) {
    return false;
  }

  const allBlanks = pageBlanks.reduce(function(all, blanks) {
    return all.concat(blanks);
  }, []);

  function answered(blanks) {
    return blanks.filter(function(blank) {
      return blank.querySelector('input[type="radio"]:checked');
    }).length;
  }

  function completed(index) {
    return answered(pageBlanks[index]) === pageBlanks[index].length;
  }

  function firstIncomplete() {
    return pageBlanks.findIndex(function(_, index) {
      return !completed(index);
    });
  }

  // 未完了の小問を飛び越えては進めない。
  function accessible(index) {
    return index >= 0 && index < pages.length &&
      pageBlanks.slice(0, index).every(function(_, i) {
        return completed(i);
      });
  }

  let current = 0;
  if (root.querySelector("[data-preexam-restore]")) {
    const incomplete = firstIncomplete();
    current = incomplete === -1 ? pages.length - 1 : incomplete;
  }

  function updateProgress() {
    const completeCount = answered(allBlanks);
    const last = current === pages.length - 1;

    position.textContent = `問${current + 1} / 全${pages.length}問`;
    localProgress.textContent =
      `この小問の回答済み：${answered(pageBlanks[current])} / ${pageBlanks[current].length}`;
    progress.textContent = `全体の回答済み：${completeCount} / ${allBlanks.length}`;

    jumps.forEach(function(button, index) {
      button.disabled = !accessible(index);
      button.setAttribute("data-complete", String(completed(index)));
      button.setAttribute("aria-label", `問${index + 1}：${completed(index) ? "回答済み" : "未完了"}`);
      if (index === current) {
        button.setAttribute("aria-current", "step");
      } else {
        button.removeAttribute("aria-current");
      }
    });

    previous.disabled = current === 0;
    next.hidden = last;
    next.disabled = last || !completed(current);
    submit.hidden = !last;
    submit.disabled = !last || completeCount !== allBlanks.length;
  }

  function showPage(index, moveFocus) {
    if (!accessible(index)) return false;

    const changed = index !== current;
    current = index;
    pages.forEach(function(page, i) {
      page.hidden = i !== current;
    });

    // 共通文は初問で開き、次問以降では必要時に展開できる。
    if (intro && (changed || !moveFocus)) {
      intro.open = current === 0;
    }

    updateProgress();
    if (moveFocus) {
      const heading = pages[current].querySelector("[data-preexam-page-heading]");
      if (heading) heading.focus({ preventScroll: true });
      navigation.scrollIntoView({ block: "start" });
    }

    return true;
  }

  previous.addEventListener("click", function() {
    showPage(current - 1, true);
  });

  next.addEventListener("click", function() {
    if (completed(current)) showPage(current + 1, true);
  });

  jumps.forEach(function(button, index) {
    button.addEventListener("click", function() {
      showPage(index, true);
    });
  });

  form.addEventListener("change", updateProgress);

  form.addEventListener("submit", function(event) {
    const incomplete = firstIncomplete();
    if (incomplete !== -1 || current !== pages.length - 1) {
      event.preventDefault();
      if (incomplete !== -1) showPage(incomplete, true);
    }
  });

  window.addEventListener("pageshow", function() {
    if (!accessible(current)) {
      showPage(firstIncomplete(), false);
    } else {
      updateProgress();
    }
  });

  // 非表示のrequired入力にブラウザがフォーカスして失敗することを避ける。
  // 上のsubmitリスナーが全空欄を確認し、サーバ側のGraderも従来通り検証する。
  form.noValidate = true;
  navigation.hidden = false;
  previous.hidden = false;
  showPage(current, false);
  return true;
}

document.addEventListener(
  "DOMContentLoaded",
  initializePreexam
);