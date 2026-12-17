const ROOT_SELECTOR = "[data-material-code-link]";
const ITEM_SELECTOR = "[data-code-link-item]";
const EXPLANATION_SELECTOR = "[data-code-link-explanation]";

const ACTIVE_CLASS = "is-active";
const LINE_HIGHLIGHT_CLASS =
  "material-code-link-line-highlight";

const PARTIAL_LINE_CLASS =
  "material-code-link-partial-line";

const SEGMENT_HIGHLIGHT_CLASS =
  "material-code-link-segment-highlight";


/* ==================================================
   操作教材内の要素を取得する
================================================== */

function getItems(root) {
  return Array.from(
    root.querySelectorAll(ITEM_SELECTOR)
  );
}

function getExplanations(root) {
  return Array.from(
    root.querySelectorAll(EXPLANATION_SELECTOR)
  );
}

function getCodeLines(root) {
  return Array.from(
    root.querySelectorAll(
      ".material-code-link-code .material-code-line"
    )
  );
}


/* ==================================================
   強調対象のデータを取得する
================================================== */

function getTargets(button) {
  try {
    const targets = JSON.parse(
      button.dataset.codeLinkTargets
    );

    if (!Array.isArray(targets)) {
      return null;
    }

    if (targets.length === 0) {
      return null;
    }

    const valid = targets.every(function (target) {
      return (
        target &&
        Number.isInteger(target.line) &&
        target.line > 0
      );
    });

    return valid ? targets : null;

  } catch (error) {
    return null;
  }
}


/* ==================================================
   強調表示を解除する
================================================== */

function clearHighlights(root) {
  getCodeLines(root).forEach(function (line) {

    line.classList.remove(
      LINE_HIGHLIGHT_CLASS,
      PARTIAL_LINE_CLASS
    );

  });

  root.querySelectorAll(
    "[data-code-link-segment]"
  ).forEach(function (segment) {

    segment.classList.remove(
      SEGMENT_HIGHLIGHT_CLASS
    );

  });
}


/* ==================================================
   コードを行単位で強調する
================================================== */

function highlightLines(root, targets, selectedId) {

  // 行全体を強調する対象
  const fullLineNumbers = new Set(
    targets.filter(function (target) {

      return typeof target.text !== "string";

    }).map(function (target) {

      return target.line;

    })
  );

  // 一部分を強調する対象
  const partialLineNumbers = new Set(
    targets.filter(function (target) {

      return typeof target.text === "string";

    }).map(function (target) {

      return target.line;

    })
  );

  getCodeLines(root).forEach(function (line) {

    const lineNumber = Number(
      line.dataset.lineNumber
    );

    if (fullLineNumbers.has(lineNumber)) {

      line.classList.add(
        LINE_HIGHLIGHT_CLASS
      );

      return;
    }

    if (!partialLineNumbers.has(lineNumber)) {
      return;
    }

    line.classList.add(
      PARTIAL_LINE_CLASS
    );

    line.querySelectorAll(
      "[data-code-link-segment]"
    ).forEach(function (segment) {

      const itemIds =
        segment.dataset.codeLinkSegment.split(" ");

      if (itemIds.includes(selectedId)) {

        segment.classList.add(
          SEGMENT_HIGHLIGHT_CLASS
        );

      }

    });

  });

}


/* ==================================================
   選択中の文章を切り替える
================================================== */

function updateSelectedItem(root, selectedId) {
  getItems(root).forEach(function (button) {
    const selected =
      button.dataset.codeLinkItem === selectedId;

    button.classList.toggle(
      ACTIVE_CLASS,
      selected
    );

    button.setAttribute(
      "aria-pressed",
      String(selected)
    );
  });
}


/* ==================================================
   解説を切り替える
================================================== */

function updateExplanation(root, selectedId) {
  getExplanations(root).forEach(function (element) {
    const selected =
      element.dataset.codeLinkExplanation === selectedId;

    element.hidden = !selected;
  });
}


/* ==================================================
   処理を選択する
================================================== */

function selectItem(root, button) {
  const selectedId =
    button.dataset.codeLinkItem;

  const targets = getTargets(button);

  if (!selectedId || !targets) {
    return false;
  }

  const existingLineNumbers = new Set(
    getCodeLines(root).map(function (line) {
      return Number(line.dataset.lineNumber);
    })
  );

  const allLinesExist = targets.every(
    function (target) {
      return existingLineNumbers.has(
        target.line
      );
    }
  );

  if (!allLinesExist) {
    return false;
  }

  const explanationExists =
    getExplanations(root).some(function (element) {
      return (
        element.dataset.codeLinkExplanation === selectedId
      );
    });

  if (!explanationExists) {
    return false;
  }

  clearHighlights(root);

  highlightLines(root, targets, selectedId);

  updateSelectedItem(root, selectedId);

  updateExplanation(root, selectedId);

  root.dataset.currentItem = selectedId;

  return true;
}


/* ==================================================
   操作教材を初期化する
================================================== */

function initializeCodeLink(root) {
  if (root.dataset.codeLinkInitialized === "true") {
    return;
  }

  const items = getItems(root);

  if (items.length === 0) {
    return;
  }

  const initialItemId =
    root.dataset.initialItem;

  const initialButton = items.find(
    function (button) {
      return (
        button.dataset.codeLinkItem === initialItemId
      );
    }
  ) || items[0];

  const initialized = selectItem(
    root,
    initialButton
  );

  if (!initialized) {
    return;
  }

  items.forEach(function (button) {
    button.disabled = false;
  });

  root.dataset.codeLinkInitialized = "true";
}


/* ==================================================
   ページ内の操作教材を初期化する
================================================== */

function initializeAllCodeLinks(scope = document) {
  if (
    scope.nodeType === 1 &&
    scope.matches(ROOT_SELECTOR)
  ) {
    initializeCodeLink(scope);
  }

  if (!scope.querySelectorAll) {
    return;
  }

  scope.querySelectorAll(ROOT_SELECTOR)
    .forEach(function (root) {
      initializeCodeLink(root);
    });
}


/* ==================================================
   文章のクリックを検知する
================================================== */

document.addEventListener("click", function (event) {
  if (!(event.target instanceof Element)) {
    return;
  }

  const button = event.target.closest(
    ITEM_SELECTOR
  );

  if (!button || button.disabled) {
    return;
  }

  const root = button.closest(
    ROOT_SELECTOR
  );

  if (!root) {
    return;
  }

  if (root.dataset.codeLinkInitialized !== "true") {
    return;
  }

  selectItem(root, button);
});


/* ==================================================
   Ajaxによって追加された教材を検知する
================================================== */

let codeLinkObserver = null;

function startCodeLinkObserver() {
  if (codeLinkObserver || !document.body) {
    return;
  }

  codeLinkObserver = new MutationObserver(
    function (mutations) {
      mutations.forEach(function (mutation) {
        mutation.addedNodes.forEach(
          function (node) {
            if (node.nodeType === 1) {
              initializeAllCodeLinks(node);
            }
          }
        );
      });
    }
  );

  codeLinkObserver.observe(document.body, {
    childList: true,
    subtree: true
  });
}


/* ==================================================
   ページ表示時の処理
================================================== */

function setupCodeLinks() {
  initializeAllCodeLinks();

  startCodeLinkObserver();
}

document.addEventListener(
  "DOMContentLoaded",
  setupCodeLinks
);

document.addEventListener(
  "turbolinks:load",
  setupCodeLinks
);

if (document.readyState !== "loading") {
  setupCodeLinks();
}


/* ==================================================
   Turbolinksのキャッシュ保存前の処理
================================================== */

document.addEventListener(
  "turbolinks:before-cache",
  function () {
    if (codeLinkObserver) {
      codeLinkObserver.disconnect();
      codeLinkObserver = null;
    }

    document.querySelectorAll(ROOT_SELECTOR)
      .forEach(function (root) {

        const items = getItems(root);

        const initialButton = items.find(
          function (button) {
            return (
              button.dataset.codeLinkItem ===
              root.dataset.initialItem
            );
          }
        ) || items[0];

        if (initialButton) {
          selectItem(root, initialButton);
        }

        clearHighlights(root);

        items.forEach(function (button) {
          button.disabled = true;
        });

        delete root.dataset.codeLinkInitialized;
        delete root.dataset.currentItem;

      });
  }
);
