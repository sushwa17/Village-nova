import React from "react";

export function VillageNovaCrestSvg({ size = 50 }: { size?: number }) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 100 100"
      aria-label="VillageNova Heritage Crest"
      style={{ flexShrink: 0 }}
    >
      <defs>
        <linearGradient id="vnTerra" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0%" stopColor="#df6f42" />
          <stop offset="55%" stopColor="#c24f2a" />
          <stop offset="100%" stopColor="#8f3316" />
        </linearGradient>
        <linearGradient id="vnBrass" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0%" stopColor="#ffe18c" />
          <stop offset="55%" stopColor="#d99528" />
          <stop offset="100%" stopColor="#986012" />
        </linearGradient>
        <linearGradient id="vnSky" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor="#fff5d1" />
          <stop offset="60%" stopColor="#fde09b" />
          <stop offset="100%" stopColor="#f5c16c" />
        </linearGradient>
        <clipPath id="vnInnerClip">
          <circle cx="50" cy="48" r="36" />
        </clipPath>
      </defs>
      {/* 3D Pedestal Shadow */}
      <circle cx="50" cy="52" r="46" fill="#7d2a10" />
      {/* Terracotta Medallion */}
      <circle cx="50" cy="48" r="46" fill="url(#vnTerra)" />
      {/* Brass Rim */}
      <circle cx="50" cy="48" r="41" fill="url(#vnBrass)" />
      {/* Inner Village Scene */}
      <g clipPath="url(#vnInnerClip)">
        <rect x="12" y="10" width="76" height="76" fill="url(#vnSky)" />
        {/* Rising Harvest Sun */}
        <circle cx="50" cy="38" r="12" fill="#f5a623" />
        <circle cx="48" cy="36" r="8" fill="#fff4b8" opacity="0.65" />
        {/* Distant Green Hill */}
        <path d="M12 59 Q38 49 88 60 L88 86 L12 86 Z" fill="#43955e" />
        {/* Penkutillu Homestead Walls & Roof */}
        <rect x="36" y="51" width="28" height="14" fill="#f8eedb" />
        <rect x="46" y="55" width="8" height="10" rx="1.5" fill="#703a1e" />
        <polygon points="29,52 50,38 71,52" fill="#c64d24" />
        {/* Foreground Paddy Terraces & Golden Path */}
        <path d="M12 60 Q45 57 55 86 L12 86 Z" fill="#2b7a4b" />
        <path d="M88 59 Q56 59 46 86 L88 86 Z" fill="#195834" />
        <path d="M47 64 Q46 74 41 86 L59 86 Q54 74 53 64 Z" fill="#e7b662" />
      </g>
      <circle
        cx="50"
        cy="48"
        r="36"
        fill="none"
        stroke="#7a4b12"
        strokeWidth="1.8"
      />
    </svg>
  );
}
