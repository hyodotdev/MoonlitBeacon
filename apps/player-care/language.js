// Pages without a language in their address are English. A browser set to another of the five languages goes on to
// the same page in that one. An address with a language in it is left alone, so a link shows what it says.
(() => {
  const ours = (tag) => {
    const [language, ...rest] = tag.toLowerCase().split('-');
    if (['en', 'ko', 'ja'].includes(language)) return language;
    if (language !== 'zh') return null;
    if (rest.includes('hans')) return 'zh-Hans';
    return rest.some((part) => ['hant', 'tw', 'hk', 'mo'].includes(part)) ? 'zh-Hant' : 'zh-Hans';
  };
  const wanted = (navigator.languages || [navigator.language]).map(ours).find(Boolean);
  if (wanted && wanted !== 'en') {
    location.replace(`/${wanted}${location.pathname}${location.search}${location.hash}`);
  }
})();
