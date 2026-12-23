/** A dedicated print document exports the whole report, including off-screen charts. */
export async function shareReportPdf(html: string, _filename: string) {
  const frame = document.createElement('iframe');
  frame.style.position = 'fixed';
  frame.style.width = '1px';
  frame.style.height = '1px';
  frame.style.opacity = '0';
  frame.style.pointerEvents = 'none';
  frame.title = 'myMovo PDF';
  await new Promise<void>((resolve, reject) => {
    frame.onload = () => {
      try {
        const target = frame.contentWindow;
        if (!target) throw new Error('Print preview unavailable');
        target.addEventListener('afterprint', () => frame.remove(), {
          once: true,
        });
        target.focus();
        target.print();
        resolve();
      } catch (error) {
        frame.remove();
        reject(error);
      }
    };
    frame.srcdoc = html;
    document.body.appendChild(frame);
  });
}
