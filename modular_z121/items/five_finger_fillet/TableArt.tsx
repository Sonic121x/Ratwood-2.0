import { memo } from 'react';

// The board, the four hit areas and the tip of the knife share a 640 × 390 frame.
export const gaps = [
  { key: 'D', x: 145, y: 145 },
  { key: 'F', x: 236, y: 94 },
  { key: 'J', x: 362, y: 95 },
  { key: 'K', x: 485, y: 171 },
];

export function position({ x, y }: { x: number; y: number }) {
  return { left: x / 640 * 100 + '%', top: y / 390 * 100 + '%' };
}

export const Hand = memo(function Hand() {
  return (
    <svg className="ff-hand" viewBox="0 0 640 390" aria-hidden="true">
      <defs>
        <linearGradient id="ff-skin" x1="0" y1="0" x2=".32" y2="1">
          <stop stopColor="#ffe1ae" />
          <stop offset=".5" stopColor="#e0a46f" />
          <stop offset=".88" stopColor="#c18356" />
          <stop offset="1" stopColor="#8f5637" />
        </linearGradient>
        <linearGradient id="ff-leather">
          <stop stopColor="#321f17" />
          <stop offset=".18" stopColor="#74402a" />
          <stop offset=".53" stopColor="#59311e" />
          <stop offset="1" stopColor="#241613" />
        </linearGradient>
        <path
          id="ff-outline"
          d="M222 402 Q223 365 197 339 Q158 302 133 257 L65 166
             C43 134 79 108 103 135 L184 223 Q201 235 194 209 L141 94
             C125 54 176 39 193 78 L244 191 Q256 216 264 189 L276 48
             C279 10 329 12 331 50 L334 187 Q337 215 349 190 L391 76
             C406 36 452 53 442 91 L402 228 Q393 263 426 248 L531 197
             C572 178 596 215 559 241 L456 311 Q397 348 399 402Z"
        />
      </defs>
      <g fill="none" strokeLinecap="round" strokeLinejoin="round">
        <g stroke="#2a140e" strokeWidth="3" opacity=".62">
          <path d="M51 53l29-18M61 59l33-22M72 64l29-18M47 43l56 12M546 302l34-19M562 306l29-18M581 311l21-14" />
          <path d="M28 308l36-25M36 317l52-36M65 309l22-14M559 52l32-18M580 51l26-19" />
        </g>
        <path stroke="#ffd187" strokeWidth="2" opacity=".31"
          d="M20 105Q89 110 133 99M508 100Q555 86 623 93M16 196Q45 191 58 194M514 337Q590 327 628 331M12 271Q58 275 100 264" />
        <use href="#ff-outline" transform="translate(5 10)" fill="#271008" stroke="#28120a" strokeWidth="8" opacity=".57" />
        <use href="#ff-outline" fill="url(#ff-skin)" stroke="#3b1f14" strokeWidth="5" />
        <use href="#ff-outline" stroke="#ffebbe" strokeOpacity=".65" strokeWidth="1.6" />
        <path fill="#6b341d" opacity=".24"
          d="M68 164L151 253Q172 283 221 334Q179 302 139 255ZM149 86L204 199Q218 238 243 255Q216 248 194 202ZM266 186L278 52L277 187Q277 223 262 241ZM350 191L396 75L363 196Q358 220 338 235ZM399 245Q398 262 430 250L523 206Q466 234 438 262Q401 295 399 245ZM419 318Q463 293 562 230L450 312L399 352Z" />
        <path fill="#ffedbd" opacity=".29"
          d="M318 51Q332 154 324 194L311 145ZM179 83Q202 121 221 175L191 133ZM422 91Q413 154 387 193L401 134ZM445 255L528 204Q501 231 445 255ZM232 248Q253 223 281 243Q250 234 232 248ZM291 231Q319 208 343 228Q320 222 291 231ZM357 244Q385 222 400 244Q379 236 357 244Z" />
        <path fill="#f6d2a4" stroke="#975836" strokeWidth="1.6"
          d="M78 159Q65 143 81 137Q92 132 105 152L86 168Z
             M155 89Q146 71 162 68Q177 63 185 86L160 98Z
             M288 50Q288 33 302 33Q318 33 318 51L316 64L287 63Z
             M399 79Q405 62 420 68Q435 73 426 92L421 101L396 91Z
             M528 211Q555 196 562 208Q568 221 542 235Z" />
        <g stroke="#8e5335" strokeWidth="2.1" opacity=".75">
          <path d="M101 196Q116 192 125 176M128 225Q142 222 152 207
                   M163 133Q185 131 198 116M188 177Q208 175 221 160M201 182L219 174
                   M279 101Q300 110 322 103M275 155Q304 165 326 155M288 164L315 165
                   M384 123Q398 135 420 138M366 168Q382 180 407 183M369 178L390 187
                   M494 225Q502 232 508 253M486 238L491 251" />
          <path d="M174 270Q182 253 201 254M222 248Q243 230 266 239M290 234Q309 219 338 228M356 245Q374 231 393 239
                   M193 276Q223 301 254 341M248 254L286 330M311 243L315 330M374 255Q349 297 350 333
                   M439 267Q397 281 381 332M265 338Q319 349 362 335" />
        </g>
        <path d="M205 348Q298 366 414 345L405 405H208Z" fill="url(#ff-leather)" stroke="#30180f" strokeWidth="4" />
        <path d="M212 357Q300 373 406 354M218 380Q295 395 403 378" stroke="#dbab69" strokeDasharray="6 5" strokeWidth="2" opacity=".82" />
        <g stroke="#452614" fill="#d2a05a" strokeWidth="3">
          <circle cx="240" cy="373" r="6" />
          <circle cx="373" cy="372" r="6" />
          <path d="M305 353L332 375L305 397L278 375Z" />
          <path d="M305 366L315 375L305 384L295 375Z" fill="#79432c" />
        </g>
      </g>
    </svg>
  );
});

export function Knife({ last, serial }: { last: number; serial: number }) {
  return (
    <div className="ff-knife" style={position(gaps[last - 1] ?? { x: 455, y: 360 })}>
      <svg key={serial} viewBox="0 0 160 128" aria-hidden="true" className={last ? 'ff-fall' : ''}>
        <g transform={`translate(0 128) scale(${last === 1 ? -1 : 1} 1) rotate(-28)`}
          stroke="#251b17" strokeWidth="2" strokeLinejoin="round">
          <path d="M0 0Q32-18 83-14V9Q42 12 0 0Z" fill="#e9e2d2" />
          <path d="M4 0Q41-13 82-12V-3Z" fill="#8c989a" stroke="none" />
          <path d="M10 1L78-2L78 6Q48 8 10 1Z" fill="#fff6de" stroke="none" />
          <path d="M51-11L42 6M58-12L51 4" stroke="#fffcf2" strokeWidth="1.6" />
          <path d="M84-10L140-9L143 6L84 7Z" fill="#653521" />
          <path d="M93-9L99 6M102-9L108 6M111-9L117 6M120-9L126 6M129-9L135 6" stroke="#301c13" strokeWidth="4" />
          <path d="M91-6H140" stroke="#de9859" opacity=".6" />
          <path d="M80-20L88-20V16H80ZM138-12L149-10L151 6L138 9Z" fill="#bf8843" />
          <path d="M83-18V13M141-9L146-8" stroke="#ffde8c" />
        </g>
      </svg>
    </div>
  );
}
