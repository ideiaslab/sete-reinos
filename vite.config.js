import { defineConfig } from 'vite';

const previewHosts = [
  'pv-768f75d4234a-a37l-dabd3566-2a91-4856-9cad-3d8240274fcb.freebuff.site',
  'xvvbfz9ain-3000.agent37.app',
];

if (process.env.__VITE_ADDITIONAL_SERVER_ALLOWED_HOSTS) {
  previewHosts.push(...process.env.__VITE_ADDITIONAL_SERVER_ALLOWED_HOSTS.split(','));
}

export default defineConfig({
  server: { host: true, port: 3000, allowedHosts: previewHosts },
  preview: { host: true, port: 3000, allowedHosts: previewHosts },
});
