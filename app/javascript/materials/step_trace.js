const ROOT_SELECTOR = "[data-material-step-trace]";

const controllers = new WeakMap();

let observer = null;
let started = false;

// ==========================================
// SP-09 コンパクト表示の初期化
// ==========================================

function initializeCompactDetails(root) {

  if (root.dataset.stepTraceCompact !== "true") {
    return;
  }

  root.querySelectorAll(
    "[data-step-trace-detail-panel]"
  ).forEach(function(panel) {

    panel.classList.add(
      "material-step-trace-detail--collapsed"
    );

  });

  root.querySelectorAll(
    "[data-step-trace-detail]"
  ).forEach(function(button) {

    button.disabled = false;

    button.setAttribute(
      "aria-expanded", "false"
    );

  });

}


// ==========================================
// SP-09 コンパクト表示の解除
// ==========================================

function restoreCompactDetails(root) {

  root.querySelectorAll(
    "[data-step-trace-detail-panel]"
  ).forEach(function(panel) {

    panel.classList.remove(
      "material-step-trace-detail--collapsed"
    );

  });

  root.querySelectorAll(
    "[data-step-trace-detail]"
  ).forEach(function(button) {

    button.disabled = true;

    button.setAttribute(
      "aria-expanded", "false"
    );

  });

}

// ==========================================
// ステップ実行型教材の初期化
// ==========================================

function initializeStepTrace(root) {

  if (controllers.has(root)) {
    return;
  }

  const states = Array.from(
    root.querySelectorAll(
      ".material-step-trace-state"
    )
  );

  const controls = root.querySelector(
    "[data-step-trace-controls]"
  );

  const progress = root.querySelector(
    "[data-step-trace-progress]"
  );

  const position = root.querySelector(
    "[data-step-trace-position]"
  );

  const progressBar = root.querySelector(
    "[data-step-trace-progress-bar]"
  );

  const buttons = Array.from(
    root.querySelectorAll(
      "[data-step-trace-action]"
    )
  );

  if (
    states.length === 0 ||
    !controls ||
    !progress ||
    !position ||
    !progressBar ||
    buttons.length !== 4
  ) {
    return;
  }

    // この教材に属するトレース表を取得する
  const traceTable = root.querySelector(
    "[data-step-trace-table]"
  );

  // トレース表のデータ行だけを取得する
  const traceRows = traceTable
    ? Array.from(
        traceTable.querySelectorAll(
          ".material-table-body > .material-table-row"
        )
      )
    : [];

  const controller = {
    root: root,
    states: states,
    controls: controls,
    progress: progress,
    position: position,
    progressBar: progressBar,
    buttons: buttons,
    traceRows: traceRows,
    currentIndex: 0
  };

  controllers.set(root, controller);

  try {

    renderStep(controller, 0);

    initializeCompactDetails(root);

    controls.hidden = false;
    progress.hidden = false;

    root.dataset.stepTraceInitialized = "true";

  } catch (error) {

    restoreStaticDisplay(root);

    console.error(
      "Step trace initialization failed.",
      error
    );

  }

}

// ==========================================
// コードの強調表示をすべて解除する
// ==========================================
function clearCodeHighlights(root) {

  root.querySelectorAll(
    ".material-step-trace-code .material-code-line"
  ).forEach(function(line) {

    line.classList.remove(
      "material-step-trace-line--active",
      "material-step-trace-line--partial"
    );

  });

  root.querySelectorAll(
    ".material-step-trace-code [data-code-link-segment]"
  ).forEach(function(segment) {

    segment.classList.remove(
      "material-step-trace-segment--active"
    );

  });

}

// ==========================================
// 現在のステップに対応するコード行を強調する
// ==========================================
function updateCodeHighlight(controller) {

  const root = controller.root;

  clearCodeHighlights(root);

  const currentState =
    controller.states[controller.currentIndex];

  if (!currentState) {
    return;
  }

  const targets = JSON.parse(
    currentState.dataset.stepTraceTargets || "[]"
  );

  if (!Array.isArray(targets)) {
    return;
  }

  const currentStepId =
    "step" + controller.currentIndex;

  // 行全体を強調する対象
  const fullLineNumbers = new Set(
    targets.filter(function(target) {

      return typeof target.text !== "string";

    }).map(function(target) {

      return target.line;

    })
  );

  // 行の一部分を強調する対象
  const partialLineNumbers = new Set(
    targets.filter(function(target) {

      return typeof target.text === "string";

    }).map(function(target) {

      return target.line;

    })
  );

  const lines = root.querySelectorAll(
    ".material-step-trace-code .material-code-line"
  );

  lines.forEach(function(line) {

    const lineNumber = Number(
      line.dataset.lineNumber
    );

    // 行全体の強調を優先する
    if (fullLineNumbers.has(lineNumber)) {

      line.classList.add(
        "material-step-trace-line--active"
      );

      return;
    }

    if (!partialLineNumbers.has(lineNumber)) {
      return;
    }

    const segments = line.querySelectorAll(
      "[data-code-link-segment]"
    );

    let hasActiveSegment = false;

    segments.forEach(function(segment) {

      const stepIds = (
        segment.dataset.codeLinkSegment || ""
      ).split(/\s+/);

      if (stepIds.includes(currentStepId)) {

        segment.classList.add(
          "material-step-trace-segment--active"
        );

        hasActiveSegment = true;

      }

    });

    if (hasActiveSegment) {

      line.classList.add(
        "material-step-trace-line--partial"
      );

    }

  });

}

// ==========================================
// 現在のSTEPに合わせてトレース表を更新する
// ==========================================
function updateTraceTable(controller) {

  const currentIndex = controller.currentIndex;

  const rowOffset = Number(
    controller.root.dataset.stepTraceRowOffset || "0"
  );

  controller.traceRows.forEach(function(row, index) {

    const stepIndex = index + rowOffset;

    const isCurrent = stepIndex === currentIndex;

    // 現在のSTEPまでの行を表示する
    row.hidden = stepIndex > currentIndex;

    // 現在のSTEPを強調する
    row.classList.toggle(
      "material-step-trace-row--current",
      isCurrent
    );

    // 現在の処理位置を支援技術にも伝える
    if (isCurrent) {

      row.setAttribute("aria-current", "step");

    } else {

      row.removeAttribute("aria-current");

    }

  });

}

// ==========================================
// 指定されたステップを表示する
// ==========================================

function renderStep(controller, requestedIndex) {

  const lastIndex = controller.states.length - 1;

  const index = Math.max(
    0,
    Math.min(requestedIndex, lastIndex)
  );

  controller.currentIndex = index;

  // 変数ボックス・矢印・解説を切り替える
  controller.states.forEach(function(state, i) {

    state.hidden = i !== index;

  });

  // STEP番号を更新する
  controller.position.textContent =
    "STEP " + index + " / " + lastIndex;

  // 進捗バーを更新する
  controller.progressBar.max =
    Math.max(lastIndex, 1);

  controller.progressBar.value =
    lastIndex === 0 ? 1 : index;

  controller.root.dataset.currentStep =
    String(index);

  // コードの強調表示を更新する
  updateCodeHighlight(controller);

  // トレース表を更新する
  updateTraceTable(controller);

  // 操作ボタンの状態を更新する
  updateButtons(controller);

}


// ==========================================
// 操作ボタンの有効・無効を切り替える
// ==========================================

function updateButtons(controller) {

  const first =
    controller.currentIndex === 0;

  const last =
    controller.currentIndex ===
    controller.states.length - 1;

  controller.buttons.forEach(function(button) {

    const action =
      button.dataset.stepTraceAction;

    switch (action) {

      case "previous":
      case "reset":
        button.disabled = first;
        break;

      case "next":
      case "last":
        button.disabled = last;
        break;

      default:
        button.disabled = true;

    }

  });

}


// ==========================================
// 操作ボタンが押されたときの処理
// ==========================================

function handleClick(event) {

  if (!(event.target instanceof Element)) {
    return;
  }

  const detailButton = event.target.closest(
    "[data-step-trace-detail]"
  );

  if (detailButton) {

    const root = detailButton.closest(ROOT_SELECTOR);

    if (
      !root ||
      !controllers.has(root) ||
      detailButton.disabled ||
      root.dataset.stepTraceCompact !== "true"
    ) {
      return;
    }

    const name = detailButton.dataset.stepTraceDetail;

    const panel = root.querySelector(
      '[data-step-trace-detail-panel="' + name + '"]'
    );

    if (!panel) {
      return;
    }

    event.preventDefault();

    const expanded =
      detailButton.getAttribute("aria-expanded") === "true";

    panel.classList.toggle(
      "material-step-trace-detail--collapsed",
      expanded
    );

    detailButton.setAttribute(
      "aria-expanded",
      String(!expanded)
    );

    return;

  }
  const button = event.target.closest(
    "[data-step-trace-action]"
  );

  if (!button || button.disabled) {
    return;
  }

  const root = button.closest(ROOT_SELECTOR);

  if (!root) {
    return;
  }

  const controller = controllers.get(root);

  if (!controller) {
    return;
  }

  event.preventDefault();

  let nextIndex = controller.currentIndex;

  switch (button.dataset.stepTraceAction) {

    case "previous":
      nextIndex -= 1;
      break;

    case "next":
      nextIndex += 1;
      break;

    case "reset":
      nextIndex = 0;
      break;

    case "last":
      nextIndex =
        controller.states.length - 1;
      break;

    default:
      return;

  }

  try {

    renderStep(controller, nextIndex);

  } catch (error) {

    restoreStaticDisplay(root);

    console.error(
      "Step trace rendering failed.",
      error
    );

  }

}


// ==========================================
// 静的表示に戻す
// ==========================================

function restoreStaticDisplay(root) {

  const controller = controllers.get(root);

  if (!controller) {
    return;
  }

  // すべてのステップを表示する
  controller.states.forEach(function(state) {

    state.hidden = false;

  });

  // 操作ボタンと進捗表示を非表示にする
  controller.controls.hidden = true;
  controller.progress.hidden = true;

  controller.buttons.forEach(function(button) {

    button.disabled = true;

  });

  // コードの強調表示を解除する
  clearCodeHighlights(root);

  // トレース表を静的表示に戻す
  controller.traceRows.forEach(function(row) {

    row.hidden = false;

    row.classList.remove(
      "material-step-trace-row--current"
    );

    row.removeAttribute("aria-current");

  });

  restoreCompactDetails(root);

  delete root.dataset.stepTraceInitialized;
  delete root.dataset.currentStep;

  controllers.delete(root);

}


// ==========================================
// ページ内の教材を検索する
// ==========================================

function initializeWithin(node) {

  if (!node) {
    return;
  }

  if (
    node instanceof Element &&
    node.matches(ROOT_SELECTOR)
  ) {

    initializeStepTrace(node);

  }

  if (typeof node.querySelectorAll === "function") {

    node.querySelectorAll(
      ROOT_SELECTOR
    ).forEach(initializeStepTrace);

  }

}


// ==========================================
// Ajaxで追加された教材にも対応する
// ==========================================

function startObserver() {

  if (observer) {
    observer.disconnect();
  }

  if (!document.body) {
    return;
  }

  observer = new MutationObserver(
    function(mutations) {

      mutations.forEach(function(mutation) {

        mutation.addedNodes.forEach(
          initializeWithin
        );

      });

    }
  );

  observer.observe(document.body, {
    childList: true,
    subtree: true
  });

}


// ==========================================
// ページ表示時の処理
// ==========================================

function start() {

  if (!started) {

    document.addEventListener(
      "click",
      handleClick
    );

    started = true;

  }

  initializeWithin(document);

  startObserver();

}


// ==========================================
// Turbolinksのキャッシュ対策
// ==========================================

document.addEventListener(
  "turbolinks:before-cache",
  function() {

    if (observer) {

      observer.disconnect();
      observer = null;

    }

    document.querySelectorAll(
      ROOT_SELECTOR
    ).forEach(restoreStaticDisplay);

  }
);


// ==========================================
// 初期化の実行
// ==========================================

document.addEventListener(
  "DOMContentLoaded",
  start
);

document.addEventListener(
  "turbolinks:load",
  start
);

if (document.readyState !== "loading") {

  start();

}