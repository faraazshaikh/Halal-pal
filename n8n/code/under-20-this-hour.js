// At most 20 crash emails an hour, so a flood of reports cannot fill the inbox.
// If the table cannot be read, the email is still sent: losing it is worse.
const key = 'crash ' + new Date().toISOString().slice(0, 13);
const row = $input.first()?.json ?? {};
const sent = row.key === key ? Number(row.total) || 0 : 0;
if (sent >= 20) return [];
return [{ json: { key, total: sent + 1 } }];
