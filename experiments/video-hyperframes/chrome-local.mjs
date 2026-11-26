import puppeteer from "puppeteer-core";

// The downloaded Windows shell crashes when it starts its GPU child here.
// Keep all browser work in one process and retain Puppeteer's private profile.
const launch = puppeteer.launch.bind(puppeteer);
puppeteer.launch = (options = {}) => launch({
  ...options,
  pipe: true,
  args: [...new Set([
    ...(options.args ?? []),
    "--disable-gpu",
    "--in-process-gpu",
    "--single-process",
  ])],
});
