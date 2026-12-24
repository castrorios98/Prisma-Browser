// PB-005C minimal extension: discard tabs and verify discarded state
// Trigger: navigate to about:blank#discard to discard all inactive tabs

browser.tabs.onUpdated.addListener((tabId, changeInfo, tab) => {
  if (changeInfo.url && changeInfo.url.includes("#discard")) {
    browser.tabs.query({}).then(tabs => {
      const toDiscard = tabs.filter(t => !t.active && !t.discarded);
      toDiscard.forEach(tab => {
        browser.tabs.discard(tab.id).catch(() => {});
      });
    });
  }
});

browser.runtime.onMessage.addListener((msg, sender, sendResponse) => {
  if (msg.action === "discard") {
    browser.tabs.discard(msg.tabId).then(() => {
      browser.tabs.get(msg.tabId).then(tab => {
        sendResponse({ success: true, discarded: tab.discarded, url: tab.url });
      });
    }).catch(err => {
      sendResponse({ success: false, error: err.message });
    });
    return true;
  }

  if (msg.action === "query") {
    browser.tabs.query({}).then(tabs => {
      const info = tabs.map(t => ({
        id: t.id,
        url: t.url,
        discarded: t.discarded,
        active: t.active,
        title: t.title
      }));
      sendResponse({ tabs: info });
    });
    return true;
  }

  if (msg.action === "discardAllInactive") {
    browser.tabs.query({}).then(tabs => {
      const toDiscard = tabs.filter(t => !t.active && !t.discarded);
      const results = [];
      let done = 0;
      if (toDiscard.length === 0) {
        sendResponse({ discarded: 0, total: tabs.length });
        return;
      }
      toDiscard.forEach(tab => {
        browser.tabs.discard(tab.id).then(() => {
          results.push({ id: tab.id, discarded: true });
        }).catch(err => {
          results.push({ id: tab.id, discarded: false, error: err.message });
        }).finally(() => {
          done++;
          if (done === toDiscard.length) {
            sendResponse({ discarded: results.filter(r => r.discarded).length, results: results });
          }
        });
      });
    });
    return true;
  }
});
