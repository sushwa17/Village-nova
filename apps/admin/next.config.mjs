/** @type {import('next').NextConfig} */
const isUnifiedVercelBuild = process.env.VERCEL_UNIFIED_BUILD === "1";

const nextConfig = {
  reactStrictMode: true,
  images: {
    unoptimized: true,
  },
  ...(isUnifiedVercelBuild
    ? {
        output: "export",
        basePath: "/admin",
        trailingSlash: true,
      }
    : {}),
};

export default nextConfig;
