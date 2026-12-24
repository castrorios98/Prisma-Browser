// PB-005F fixture-only bridge. The API is inert outside the test fixture path.
(function () {
  if (location.protocol !== "file:") return;

  function send(msg) {
    return browser.runtime.sendMessage(msg);
  }

  async function call(msg) {
    return JSON.stringify(await send(msg));
  }

  window.__pb005f = {
    self: function () { return call({ type: "pb005f.self" }); },
    discover: function () { return call({ type: "pb005f.discover" }); },
    setScope: function (allowedIds) { return call({ type: "pb005f.setScope", allowedIds: allowedIds }); },
    queryTabs: function () { return call({ type: "pb005f.queryTabs" }); },
    getTab: function (tabId) { return call({ type: "pb005f.getTab", tabId: tabId }); },
    discard: function (tabId, direct) { return call({ type: "pb005f.discard", tabId: tabId, direct: !!direct }); },
    update: function (tabId, props) { return call({ type: "pb005f.update", tabId: tabId, props: props || { active: true } }); },
    getDownloads: function (tabId) { return call({ type: "pb005f.getDownloads", tabId: tabId }); }
  };
})();