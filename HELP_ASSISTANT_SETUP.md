# AI Help Assistant setup

1. Upload all app files, especially the new `index.html` and `sw.js` (the Help button is built into `index.html`).
2. Create an API key at https://console.anthropic.com and set a monthly spend limit (AI answers are paid).
3. In Supabase > Edge Functions, create a function named `help-assistant` and paste in `supabase_functions/help-assistant/index.ts`. Deploy it.
4. In Supabase > Edge Functions > Secrets, add `ANTHROPIC_API_KEY` with your key.
5. Open the app, tap "? Help" and ask a question.

Until steps 2-4 are done, the Help button answers from short built-in guides.
If AI never answers, check the function's logs.
