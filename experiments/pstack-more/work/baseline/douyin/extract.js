// Runs inside a Douyin post page (note or video). Returns the post's own text and images, not the feed around it.
// Rule (2026-11-29, three posts): the caption is the longest <span> under the detail root that holds no
// data-e2e widget and sits outside comments, author card and related videos.
(() => {
  // The feed modal (/jingxuan?modal_id=<id>) carries a video as modal-video-container with video-desc.
  const root = document.querySelector('[data-e2e=note-detail],[data-e2e=video-detail],[data-e2e=modal-video-container]');
  if (!root) return { url: location.href, caption: '', root: null };   // not rendered yet: the caller retries
  const skip = '[data-e2e=comment-list],[data-e2e=user-info],[data-e2e=related-video]';
  let caption = '';
  const desc = root.querySelector('[data-e2e=video-desc]');
  if (desc) caption = (desc.innerText || '').trim();
  else for (const s of root.querySelectorAll('span')) {
    if (s.closest(skip) || s.querySelector('[data-e2e]')) continue;
    const t = (s.innerText || '').trim();
    if (t.length > caption.length) caption = t;
  }
  const meta = document.querySelector('meta[name=description]');
  // In the feed modal the page-level user-info can belong to the feed behind it; the modal's own nickname wins.
  const author = root.querySelector('[data-e2e=feed-video-nickname]') || document.querySelector('[data-e2e=user-info]');
  const time = [...root.querySelectorAll('span')].map(s => s.innerText || '')
    .find(t => /\d{4}-\d{2}-\d{2} \d{2}:\d{2}/.test(t) && t.length < 40);
  return {
    url: location.href,
    kind: root.getAttribute('data-e2e') === 'note-detail' ? 'note' : 'video',
    title: document.title.replace(/ - 抖音$/, ''),
    caption,
    description: meta ? meta.content : '',
    author: author ? (author.innerText || '').split('\n')[0].replace(/粉丝[\s\S]*$/, '').trim() : '',
    published: time || '',
    images: [...new Set([...root.querySelectorAll('img')].map(i => i.src).filter(s => s.includes('aweme-images')))],
    root: root.getAttribute('data-e2e') || root.tagName
  };
})()
