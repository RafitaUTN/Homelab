(function() {
  'use strict';

  // SVG icons for resource metrics
  var ICONS = {
    CPU: '<svg stroke="currentColor" fill="none" stroke-width="2" viewBox="0 0 24 24" stroke-linecap="round" stroke-linejoin="round" class="w-5 h-5 mb-1 opacity-80" xmlns="http://www.w3.org/2000/svg"><rect x="4" y="4" width="16" height="16" rx="2" ry="2"></rect><rect x="9" y="9" width="6" height="6"></rect><line x1="9" y1="1" x2="9" y2="4"></line><line x1="15" y1="1" x2="15" y2="4"></line><line x1="9" y1="20" x2="9" y2="23"></line><line x1="15" y1="20" x2="15" y2="23"></line><line x1="20" y1="9" x2="23" y2="9"></line><line x1="20" y1="14" x2="23" y2="14"></line><line x1="1" y1="9" x2="4" y2="9"></line><line x1="1" y1="14" x2="4" y2="14"></line></svg>',
    MEM: '<svg stroke="currentColor" fill="currentColor" stroke-width="0" viewBox="0 0 640 512" class="w-5 h-5 mb-1 opacity-80" xmlns="http://www.w3.org/2000/svg"><path d="M640 130.94V96c0-17.67-14.33-32-32-32H32C14.33 64 0 78.33 0 96v34.94c18.6 6.61 32 24.19 32 45.06s-13.4 38.45-32 45.06V320h640v-98.94c-18.6-6.61-32-24.19-32-45.06s13.4-38.45 32-45.06zM224 256h-64V128h64v128zm128 0h-64V128h64v128zm128 0h-64V128h64v128zM0 448h64v-26.67c0-8.84 7.16-16 16-16s16 7.16 16 16V448h128v-26.67c0-8.84 7.16-16 16-16s16 7.16 16 16V448h128v-26.67c0-8.84 7.16-16 16-16s16 7.16 16 16V448h128v-26.67c0-8.84 7.16-16 16-16s16 7.16 16 16V448h64v-96H0v96z"></path></svg>',
    RX: '<svg stroke="currentColor" fill="none" stroke-width="2" viewBox="0 0 24 24" stroke-linecap="round" stroke-linejoin="round" class="w-5 h-5 mb-1 opacity-80" xmlns="http://www.w3.org/2000/svg"><path d="M21 15v4a2 2 0 01-2 2H5a2 2 0 01-2-2v-4"></path><polyline points="7 10 12 15 17 10"></polyline><line x1="12" y1="15" x2="12" y2="3"></line></svg>',
    TX: '<svg stroke="currentColor" fill="none" stroke-width="2" viewBox="0 0 24 24" stroke-linecap="round" stroke-linejoin="round" class="w-5 h-5 mb-1 opacity-80" xmlns="http://www.w3.org/2000/svg"><path d="M21 15v4a2 2 0 01-2 2H5a2 2 0 01-2-2v-4"></path><polyline points="17 8 12 3 7 8"></polyline><line x1="12" y1="3" x2="12" y2="15"></line></svg>'
  };

  var LABEL_MAP = {
    CPU: 'CPU',
    MEM: 'MEM', MEMORIA: 'MEM', MEMORY: 'MEM', RAM: 'MEM',
    RECIBIDO: 'RX', RX: 'RX', DOWNLOAD: 'RX', RECIBIDOS: 'RX',
    TRANSMITIDO: 'TX', TX: 'TX', UPLOAD: 'TX', TRANSMITIDOS: 'TX', ENVIADO: 'TX'
  };

  function getIconKey(label) {
    var upper = label.toUpperCase().trim();
    return LABEL_MAP[upper] || null;
  }

  function addIconToBlock(block) {
    if (block.querySelector('.metric-icon')) return;
    var labelEl = block.querySelector('.font-bold.text-xs');
    if (!labelEl) return;
    var iconKey = getIconKey(labelEl.textContent);
    if (!iconKey) return;

    var wrapper = document.createElement('div');
    wrapper.className = 'metric-icon flex justify-center mb-1 mt-1';
    wrapper.innerHTML = ICONS[iconKey];

    var valueEl = block.querySelector('.font-thin.text-sm');
    if (valueEl) block.insertBefore(wrapper, valueEl);
  }

  function processMetricBlocks() {
    var blocks = document.querySelectorAll('.service-block:not(.metric-processed)');
    blocks.forEach(function(b) {
      addIconToBlock(b);
      b.classList.add('metric-processed');
    });
  }

  var obs = new MutationObserver(processMetricBlocks);
  obs.observe(document.body || document.documentElement, { childList: true, subtree: true });
  processMetricBlocks();
})();
