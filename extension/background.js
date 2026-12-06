const APP = 'https://engbakrmaher-alt.github.io/mada-app/app/';

chrome.runtime.onInstalled.addListener(() => {
  chrome.contextMenus.create({ id: 'mada', title: 'ابحث في مدى: "%s"', contexts: ['selection'] });
});

chrome.contextMenus.onClicked.addListener((info) => {
  if (info.menuItemId !== 'mada' || !info.selectionText) return;
  const word = info.selectionText.trim().split(/\s+/).slice(0, 4).join(' ').slice(0, 60);
  chrome.tabs.create({ url: APP + '?q=' + encodeURIComponent(word) });
});
