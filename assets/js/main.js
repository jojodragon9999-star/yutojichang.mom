(function () {
  "use strict";

  var cfg = window.YOUTU_CONFIG || {};

  // 1. 统一控制活动模块显隐（支持后续通过 site-config.js 一键开启/关闭）
  var promoSection = document.getElementById("newyear-promo");
  if (promoSection && cfg.promo && cfg.promo.enabled === false) {
    promoSection.hidden = true;
  }

  // 2. 优惠码一键复制 + 降级手动选择
  var copyBtn = document.getElementById("copy-promo-btn");
  var codeEl = document.getElementById("promo-code-value");
  var statusEl = document.getElementById("copy-promo-status");

  function selectCodeText() {
    if (!codeEl) return;
    try {
      var range = document.createRange();
      range.selectNodeContents(codeEl);
      var sel = window.getSelection();
      if (sel) {
        sel.removeAllRanges();
        sel.addRange(range);
      }
    } catch (e) {
      // ignore selection error
    }
  }

  function showStatus(msg, isError) {
    if (!statusEl) return;
    statusEl.textContent = msg;
    statusEl.className = "promo-status " + (isError ? "is-error" : "is-success");
  }

  if (copyBtn && codeEl) {
    copyBtn.addEventListener("click", function () {
      var code = (codeEl.textContent || "").trim();
      if (!code) return;

      if (navigator.clipboard && window.isSecureContext) {
        navigator.clipboard.writeText(code).then(
          function () {
            showStatus("已复制优惠码：" + code + "，可在结算页粘贴使用。", false);
            copyBtn.textContent = "已复制";
            setTimeout(function () {
              copyBtn.textContent = "复制优惠码";
            }, 2400);
          },
          function () {
            fallbackCopy(code);
          }
        );
      } else {
        fallbackCopy(code);
      }
    });
  }

  function fallbackCopy(code) {
    var succeeded = false;
    try {
      var ta = document.createElement("textarea");
      ta.value = code;
      ta.setAttribute("readonly", "");
      ta.style.position = "fixed";
      ta.style.opacity = "0";
      document.body.appendChild(ta);
      ta.select();
      succeeded = document.execCommand("copy");
      document.body.removeChild(ta);
    } catch (e) {
      succeeded = false;
    }

    if (succeeded) {
      showStatus("已复制优惠码：" + code + "，可在结算页粘贴使用。", false);
      if (copyBtn) {
        copyBtn.textContent = "已复制";
        setTimeout(function () {
          copyBtn.textContent = "复制优惠码";
        }, 2400);
      }
    } else {
      selectCodeText();
      showStatus("当前浏览器限制自动复制，已为您选中优惠码，请按 Ctrl+C 或长按复制。", true);
    }
  }

  // 3. 移动端导航抽屉开关（无 JS 时导航仍可展开访问）
  var navToggle = document.getElementById("nav-toggle");
  var navMenu = document.getElementById("primary-nav");
  if (navToggle && navMenu) {
    navToggle.addEventListener("click", function () {
      var expanded = navToggle.getAttribute("aria-expanded") === "true";
      navToggle.setAttribute("aria-expanded", String(!expanded));
      navMenu.classList.toggle("is-open", !expanded);
    });

    navMenu.addEventListener("click", function (e) {
      if (e.target && e.target.tagName === "A" && navMenu.classList.contains("is-open")) {
        navToggle.setAttribute("aria-expanded", "false");
        navMenu.classList.remove("is-open");
      }
    });
  }

  // 4. 按用量快速推荐套餐（渐进增强：JS 可用时展示）
  var finder = document.getElementById("plan-finder");
  var usageSel = document.getElementById("finder-usage");
  var deviceSel = document.getElementById("finder-devices");
  var cycleSel = document.getElementById("finder-cycle");
  var resultEl = document.getElementById("finder-result-text");

  if (finder && usageSel && deviceSel && cycleSel && resultEl) {
    finder.hidden = false;

    var planMap = {
      payg: {
        name: "轻量不限时包（¥50/次 · 共 50GB）",
        reason: "一次性购买永久有效、不按月刷新，适合低频或备用需求（不参与优惠活动）。"
      },
      annual: {
        name: "年费小礼包（¥96/年 · 折合 ¥8/月 · 60GB/月）",
        reason: "年付门槛低、含原生 IP 与不限设备，适合轻量检索、AI 问答与学生党。"
      },
      basic: {
        name: "基础版 Basic（¥25/月 · 150GB/月）",
        reason: "按月灵活续费、全节点 ×1，适合日常办公、网页浏览与轻度影音。"
      },
      standard: {
        name: "标准版 Standard（¥50/月 · 300GB/月）",
        reason: "每月 300GB 周期刷新，适合经常看高清视频、线上会议与多设备同时在线。"
      },
      pro: {
        name: "专业版 Pro（¥100/月 · 600GB/月）",
        reason: "每月 600GB 大容量，适合大文件传输、高频视频与重度多端用户。"
      },
      ultimate: {
        name: "旗舰版 Ultimate（¥200/月 · 1.5TB/月）",
        reason: "每月 1.5TB 旗舰容量，适合多设备持续大流量与高频 4K 影音。"
      }
    };

    function updateRecommendation() {
      var usage = usageSel.value;
      var devices = deviceSel.value;
      var cycle = cycleSel.value;
      var key = "basic";

      if (cycle === "payg" || usage === "backup") {
        key = "payg";
      } else if (usage === "heavy") {
        key = devices === "many" ? "ultimate" : "pro";
      } else if (usage === "stream") {
        key = devices === "many" ? "pro" : "standard";
      } else if (usage === "daily") {
        key = devices === "many" ? "standard" : "basic";
      } else {
        key = cycle === "annual" ? "annual" : "basic";
      }

      var item = planMap[key];
      resultEl.innerHTML = "推荐优先查看：<strong>" + item.name + "</strong> — " + item.reason;

      var cards = document.querySelectorAll(".plan-card[data-plan]");
      for (var i = 0; i < cards.length; i++) {
        cards[i].classList.toggle("is-matched", cards[i].getAttribute("data-plan") === key);
      }
    }

    usageSel.addEventListener("change", updateRecommendation);
    deviceSel.addEventListener("change", updateRecommendation);
    cycleSel.addEventListener("change", updateRecommendation);
    updateRecommendation();
  }
})();
