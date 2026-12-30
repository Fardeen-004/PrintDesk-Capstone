(function(root, factory) {
  const api = factory();
  if (typeof module === 'object' && module.exports) module.exports = api;
  else root.PrintDesk = api;
})(typeof globalThis !== 'undefined' ? globalThis : this, function() {
  'use strict';

  const categories = ['Training notes', 'Assignment', 'Report', 'Other'];

  const rates = {
    monochrome: 2,
    colour: 8
  };

  function calculateCharge(pages, printMode) {
    if (!Number.isInteger(pages) || pages < 1 || pages > 500) {
      throw Error('Enter a whole page count between 1 and 500.');
    }

    if (!Object.hasOwn(rates, printMode)) {
      throw Error('Select a valid printing mode.');
    }

    return pages * rates[printMode];
  }

  function register(records, input, id, now = new Date().toISOString()) {
    const job = typeof input.job === 'string'
      ? input.job.trim().toUpperCase()
      : '';

    const pagesText = typeof input.pages === 'number'
      ? String(input.pages)
      : typeof input.pages === 'string'
        ? input.pages.trim()
        : '';

    const pages = Number(pagesText);

    if (!/^PD-\d{3,6}$/.test(job)) {
      throw Error('Enter PD- followed by 3 to 6 digits.');
    }

    if (!categories.includes(input.category)) {
      throw Error('Select a valid document category.');
    }

    if (!/^\d+$/.test(pagesText) ||
        !Number.isInteger(pages) ||
        pages < 1 ||
        pages > 500) {
      throw Error('Enter a whole page count between 1 and 500.');
    }

    if (!id || records.some(r => r.id === id)) {
      throw Error('Missing or duplicate record ID.');
    }

    if (records.some(r => r.job === job)) {
      throw Error('This job ID is already registered.');
    }

    if (Number.isNaN(Date.parse(now))) {
      throw Error('Invalid request timestamp.');
    }

    const record = {
      id,
      job,
      category: input.category,
      pages,
      createdAt: now,
      status: 'pending'
    };

    // Preserve compatibility with the original V1 API.
    // The V2 interface always supplies printMode.
    if (input.printMode !== undefined) {
      record.printMode = input.printMode;
      record.estimatedCharge = calculateCharge(
        pages,
        input.printMode
      );
    }

    return [...records, record];
  }

  function complete(records, id, now = new Date().toISOString()) {
    if (!records.some(r => r.id === id && r.status === 'pending')) {
      throw Error('Pending job not found.');
    }

    if (Number.isNaN(Date.parse(now))) {
      throw Error('Invalid completion timestamp.');
    }

    return records.map(r =>
      r.id === id
        ? {...r, status: 'completed', completedAt: now}
        : r
    );
  }

  const filter = (records, status) =>
    records.filter(r => status === 'all' || r.status === status);

  const totals = records => ({
    total: records.length,
    pending: records.filter(r => r.status === 'pending').length,
    completed: records.filter(r => r.status === 'completed').length,
    pages: records.reduce((sum, r) => sum + r.pages, 0)
  });

  function formatCharge(record) {
    if (
      !Object.hasOwn(rates, record.printMode) ||
      !Number.isFinite(record.estimatedCharge)
    ) {
      return 'Not priced';
    }

    return '₹' + record.estimatedCharge.toFixed(2);
  }

  return {
    categories,
    rates,
    calculateCharge,
    register,
    complete,
    filter,
    totals,
    formatCharge
  };
});