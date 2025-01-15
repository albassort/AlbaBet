import App from '@app/App.svelte';
import './main.css';

const target = document.getElementById('app') as Element;

if (import.meta.env.DEV && !(target instanceof HTMLElement)) {
  throw new Error(
    'Root element not found. Did you forget to add it to your index.html? Or maybe the id attribute got mispelled?',
  );
}

const app = new App({
  target,
});

export default app;
