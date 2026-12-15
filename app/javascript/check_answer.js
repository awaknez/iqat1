function check_answer() {

  // 従来の背景画像読み込み処理
  const images = document.querySelectorAll(".question_image");

  images.forEach(function(image) {

    const imageUrl = image.style.backgroundImage
      .slice(4, -1)
      .replace(/['"]/g, "");

    if (!imageUrl) {
      return;
    }

    const img = new Image();

    img.onload = function() {
      image.classList.add("loaded");
    };

    img.src = imageUrl;

  });

  // 問題演習画面の要素を取得
  const buttonList = document.getElementById("button-list");
  const seeAnsButton = document.getElementById("seeAnsButton");
  const commentaryArea = document.getElementById("commentaryArea");
  const resultArea = document.getElementById("resultArea");
  const resultElement = document.getElementById("result");
  const chosenNameElement = document.getElementById("chosenName");

  // 問題演習画面以外では処理しない
  if (
    !buttonList ||
    !seeAnsButton ||
    !commentaryArea ||
    !resultArea ||
    !resultElement ||
    !chosenNameElement
  ) {
    return;
  }

  // イベントの重複登録を防止
  if (buttonList.dataset.initialized === "true") {
    return;
  }

  buttonList.dataset.initialized = "true";

  const buttons = [
    ...buttonList.querySelectorAll(".buttons"),
    seeAnsButton
  ];

  function getNextButtons() {
    return document.querySelectorAll(".nextQuestion");
  }

  let isSubmitting = false;
  let isAnswered = false;
  let isNavigating = false;

  // 通信中のボタン操作を制御
  function setSubmitting(value) {

    isSubmitting = value;

    buttons.forEach(function(button) {
      button.disabled =
        value || isAnswered || isNavigating;
    });

    getNextButtons().forEach(function(button) {
      button.disabled = value || isNavigating;
    });

  }

  // 次の問題への二重送信を防止
  document.addEventListener("submit", function(event) {

    const form = event.target;

    if (!form.querySelector(".nextQuestion")) {
      return;
    }

    if (!buttonList.isConnected) {
      return;
    }

    if (isSubmitting || isNavigating) {

      event.preventDefault();
      return;

    }

    isNavigating = true;

    setSubmitting(false);

  });

  // 通信失敗時の処理
  function showError(message) {

    resultElement.className = "h5 text-danger text-center";
    resultElement.textContent = message;

    chosenNameElement.textContent = "";

    commentaryArea.style.display = "none";

    setSubmitting(false);

  }

  // 解答ボタンの処理
  buttons.forEach(function(button) {

    button.addEventListener("click", function(event) {

      event.preventDefault();

      if (isSubmitting || isAnswered || isNavigating) {
        return;
      }

      const tokenElement =
        document.querySelector('meta[name="csrf-token"]');

      if (!tokenElement) {
        showError("ページを再読み込みしてください。");
        return;
      }

      const choiceId = button.dataset.choiceId;
      const choiceName = button.dataset.choiceName;
      const questionId = button.dataset.questionId;

      setSubmitting(true);

      // 通信中の表示
      resultElement.className = "h5 text-center text-secondary";
      resultElement.textContent = "解答を確認しています…";

      chosenNameElement.textContent = "";

      resultArea.scrollIntoView({
        behavior: "smooth",
        block: "start"
      });

      const xhr = new XMLHttpRequest();

      xhr.open("POST", "/questions/check", true);

      xhr.setRequestHeader(
        "Content-Type",
        "application/x-www-form-urlencoded"
      );

      xhr.setRequestHeader(
        "X-CSRF-Token",
        tokenElement.content
      );

      xhr.timeout = 15000;

      xhr.onload = function() {

        let data;

        try {
          data = JSON.parse(xhr.responseText);
        } catch (error) {
          showError("解答結果を取得できませんでした。");
          return;
        }

        if (xhr.status !== 200) {

          showError(
            data.message ||
            "通信に失敗しました。もう一度お試しください。"
          );

          return;

        }

        // 解説HTMLが正常に取得できたか確認
        if (
          typeof data.explanation_html !== "string" ||
          data.explanation_html.trim() === ""
        ) {
          showError("解説データを取得できませんでした。");
          return;
        }

        resultElement.className = "h4 text-center";

        // 正誤判定の結果を表示
        switch (data.status) {

          case "correct":

            resultElement.textContent = "正解！ ◯";
            resultElement.classList.add("text-success");

            break;

          case "incorrect":

            resultElement.textContent = "残念。不正解 ×";
            resultElement.classList.add("text-danger");

            break;

          case "revealed":

            resultElement.textContent = "正解・解説";
            resultElement.classList.add("text-primary");

            break;

          default:

            showError("解答結果が正しくありません。");
            return;

        }

        // 選択した解答を表示
        chosenNameElement.textContent =
          data.status === "revealed"
            ? "解答を確認しました。"
            : "あなたの解答：" + choiceName;

        // サーバーから取得した解説HTMLを挿入
        commentaryArea.innerHTML = data.explanation_html;

        // 正常に通信できた場合のみ解説を表示
        commentaryArea.style.display = "block";

        isAnswered = true;

        setSubmitting(false);

        buttonList.style.display = "none";
        seeAnsButton.style.display = "none";

      };

      xhr.onerror = function() {

        showError(
          "通信に失敗しました。もう一度お試しください。"
        );

      };

      xhr.ontimeout = function() {

        showError(
          "通信に時間がかかっています。もう一度お試しください。"
        );

      };

      xhr.send(
        "choice_id=" + encodeURIComponent(choiceId) +
        "&question_id=" + encodeURIComponent(questionId)
      );

    });

  });

}

document.addEventListener("turbolinks:load", check_answer);
window.addEventListener("load", check_answer);