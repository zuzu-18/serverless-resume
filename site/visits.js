// Counts each browser session once. The page works the same if the counter is unavailable.
(async () => {
  try {
    let first = true;
    try { first = !sessionStorage.getItem('counted'); } catch { /* storage is blocked */ }
    const reply = await fetch('/api/visits', { method: first ? 'POST' : 'GET' });
    if (!reply.ok) return;
    const { count } = await reply.json();
    try { sessionStorage.setItem('counted', '1'); } catch { /* storage is blocked */ }
    const footer = document.getElementById('visits');
    footer.textContent = `Visited ${count.toLocaleString()} ${count === 1 ? 'time' : 'times'}`;
    footer.hidden = false;
  } catch { /* leave the counter hidden */ }
})();
