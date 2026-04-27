/** @type {import('next').NextConfig} */
const isDev = process.env.NODE_ENV === "development";
/** Set `STATIC_EXPORT=1` for `yarn build` so `out/` is emitted for FastAPI static hosting. */
const staticExport = process.env.STATIC_EXPORT === "1";
const apiProxyTarget = (
  process.env.NEXT_API_PROXY_TARGET ?? "http://127.0.0.1:8000"
).replace(/\/$/, "");

const nextConfig = {
  ...(staticExport ? { output: "export" } : {}),
  trailingSlash: true,
  images: {
    unoptimized: true,
  },
  /** Dev-only: same-origin `/api` and `/ws` proxy to FastAPI (avoids `output: export` + rewrites warning). */
  ...(isDev
    ? {
        async rewrites() {
          return [
            {
              source: "/api/:path*",
              destination: `${apiProxyTarget}/api/:path*`,
            },
            {
              source: "/ws/:path*",
              destination: `${apiProxyTarget}/ws/:path*`,
            },
          ];
        },
      }
    : {}),
  webpack: (config, { dev }) => {
    // Dev-only: stale webpack filesystem cache can reference missing numeric chunks (e.g. ./948.js)
    // after refactors or interrupted compiles—especially when loading the internal _not-found route.
    if (dev) {
      config.cache = false;
    }
    return config;
  },
};

export default nextConfig;
