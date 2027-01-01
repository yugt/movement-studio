// Thirteen silhouettes drawn for this model, in a square of -1 to 1 with y up.

const shape = (points) =>
  points.split(" ").map((p) => p.split(",").map(Number));

function fill(ctx, points) {
  ctx.beginPath();
  shape(points).forEach(([x, y], i) =>
    i ? ctx.lineTo(x, y) : ctx.moveTo(x, y),
  );
  ctx.closePath();
  ctx.fill();
}

function line(ctx, points, width = 0.13) {
  ctx.beginPath();
  shape(points).forEach(([x, y], i) =>
    i ? ctx.lineTo(x, y) : ctx.moveTo(x, y),
  );
  ctx.lineWidth = width;
  ctx.stroke();
}

function disc(ctx, x, y, r, ry = r) {
  ctx.beginPath();
  ctx.ellipse(x, y, r, ry, 0, 0, 2 * Math.PI);
  ctx.fill();
}

export const figures = {
  Aries(ctx) {
    fill(ctx, "-.2,.35 .2,.35 .16,-.45 0,-.75 -.16,-.45");
    for (const s of [-1, 1]) {
      ctx.beginPath();
      ctx.ellipse(s * 0.45, 0.25, 0.34, 0.4, 0, 0, 2 * Math.PI);
      ctx.lineWidth = 0.18;
      ctx.stroke();
    }
  },
  Taurus(ctx) {
    fill(ctx, "-.45,.2 .45,.2 .25,-.4 .22,-.75 -.22,-.75 -.25,-.4");
    line(ctx, "-.9,.8 -.75,.4 -.35,.22", 0.17);
    line(ctx, ".9,.8 .75,.4 .35,.22", 0.17);
  },
  Gemini(ctx) {
    for (const x of [-0.4, 0.4]) {
      disc(ctx, x, 0.6, 0.2);
      line(ctx, `${x},.4 ${x},-.2`, 0.28);
      line(ctx, `${x - 0.2},-.85 ${x},-.15 ${x + 0.2},-.85`);
    }
    line(ctx, "-.75,0 -.4,.3 .4,.3 .75,0");
  },
  Cancer(ctx) {
    disc(ctx, 0, -0.05, 0.45, 0.35);
    for (const s of [-1, 1]) {
      for (const [y, e] of [
        [0.1, 0.25],
        [-0.1, -0.15],
        [-0.25, -0.55],
        [-0.32, -0.85],
      ])
        line(ctx, `${s * 0.35},${y} ${s * 0.72},${y + 0.08} ${s * 0.92},${e}`);
      line(ctx, `${s * 0.25},.2 ${s * 0.6},.45 ${s * 0.45},.68`, 0.16);
      line(ctx, `${s * 0.45},.68 ${s * 0.2},.86`, 0.2);
      line(ctx, `${s * 0.45},.68 ${s * 0.5},.9`);
    }
  },
  // Walking to the right, head turned to the viewer, tail looped up.
  Leo(ctx) {
    fill(
      ctx,
      "-.62,.18 -.4,.26 0,.18 .22,.28 .28,.55 .48,.68 .68,.66 .82,.5 .84,.36 " +
        ".96,.24 .94,.08 .8,.04 .78,-.08 .64,-.1 .54,-.22 .5,-.38 .62,-.62 " +
        ".74,-.66 .72,-.76 .5,-.74 .34,-.42 .22,-.24 .06,-.22 .12,-.46 " +
        ".26,-.62 .24,-.72 .04,-.7 -.1,-.44 -.16,-.22 -.34,-.2 -.44,-.38 " +
        "-.38,-.64 -.28,-.68 -.3,-.76 -.52,-.74 -.6,-.46 -.6,-.28 -.7,-.4 " +
        "-.66,-.62 -.56,-.68 -.6,-.76 -.78,-.72 -.86,-.42 -.76,-.12 -.74,.08",
    );
    line(ctx, "-.68,.12 -.86,.16 -.98,.36 -.94,.58 -.8,.66 -.72,.56", 0.08);
  },
  // Kneeling with an ear of corn.
  Virgo(ctx) {
    disc(ctx, -0.02, 0.66, 0.17);
    fill(ctx, "-.16,.72 -.46,.74 -.6,.52 -.4,.58 -.24,.4 -.1,.52");
    fill(
      ctx,
      "-.18,.46 .1,.46 .2,.14 .1,-.08 .44,-.2 .56,-.52 .82,-.62 .78,-.76 " +
        ".3,-.74 .24,-.42 .02,-.4 -.14,-.62 -.66,-.76 -.74,-.62 -.36,-.46 " +
        "-.24,-.16 -.12,.06",
    );
    line(ctx, ".04,.34 .34,.12 .62,.28", 0.12);
    line(ctx, "-.12,.34 -.36,.06 -.06,-.04", 0.11);
    line(ctx, ".6,.06 .68,.78", 0.07);
    for (const y of [0.42, 0.58, 0.74])
      line(ctx, `.52,${y + 0.1} .66,${y} .82,${y + 0.1}`, 0.08);
  },
  Libra(ctx) {
    line(ctx, "0,.75 0,-.6");
    line(ctx, "-.72,.5 .72,.5");
    fill(ctx, "-.45,-.75 .45,-.75 .2,-.55 -.2,-.55");
    for (const x of [-0.72, 0.72]) {
      line(ctx, `${x - 0.22},-.05 ${x},.5 ${x + 0.22},-.05`, 0.07);
      fill(
        ctx,
        `${x - 0.28},-.05 ${x + 0.28},-.05 ${x + 0.15},-.25 ${x - 0.15},-.25`,
      );
    }
  },
  Scorpius(ctx) {
    disc(ctx, -0.05, -0.1, 0.3, 0.24);
    line(ctx, ".2,-.15 .55,-.2 .8,.05 .78,.45 .52,.66 .38,.5", 0.16);
    for (const s of [-0.5, -0.2, 0.1])
      line(ctx, `${s},.25 ${s + 0.1},-.1 ${s},-.55`, 0.09);
    line(ctx, "-.3,0 -.6,.25 -.62,.55", 0.13);
    line(ctx, "-.3,-.2 -.75,-.2 -.9,.05", 0.13);
  },
  // Holding the serpent across his waist.
  Ophiuchus(ctx) {
    disc(ctx, 0, 0.68, 0.18);
    fill(ctx, "-.24,.45 .24,.45 .14,-.2 -.14,-.2");
    line(ctx, "-.08,-.15 -.28,-.85", 0.17);
    line(ctx, ".08,-.15 .28,-.85", 0.17);
    line(
      ctx,
      "-.9,.55 -.7,.35 -.75,.05 -.35,-.02 .1,.2 .55,.05 .8,.25 .68,.62 .9,.72",
      0.13,
    );
  },
  Sagittarius(ctx) {
    line(ctx, "-.75,-.75 .72,.72", 0.11);
    fill(ctx, ".85,.85 .35,.72 .72,.35");
    ctx.beginPath();
    ctx.arc(-0.15, -0.15, 0.75, -0.25, Math.PI / 2 + 0.25);
    ctx.lineWidth = 0.14;
    ctx.stroke();
    line(ctx, "-.75,-.45 -.45,-.75", 0.1);
  },
  Capricornus(ctx) {
    fill(ctx, "-.7,.3 -.35,.42 .1,.15 .25,-.2 -.25,-.25 -.45,.05");
    line(ctx, "-.5,.4 -.35,.82 -.05,.85", 0.13);
    line(
      ctx,
      ".05,-.05 .45,-.35 .42,-.68 .08,-.65 .1,-.42 .55,-.3 .82,-.02",
      0.16,
    );
    line(ctx, "-.3,-.15 -.45,-.7 -.65,-.72", 0.13);
  },
  Aquarius(ctx) {
    for (const y of [0.25, -0.3])
      line(
        ctx,
        `-.85,${y} -.45,${y + 0.3} 0,${y} .45,${y + 0.3} .85,${y}`,
        0.17,
      );
  },
  Pisces(ctx) {
    for (const s of [-1, 1]) {
      disc(ctx, s * 0.1, s * 0.42, 0.45, 0.19);
      fill(
        ctx,
        `${-s * 0.25},${s * 0.42} ${-s * 0.7},${s * 0.68} ${-s * 0.7},${s * 0.16}`,
      );
    }
    line(ctx, ".5,.38 .2,0 -.5,-.38", 0.06);
  },
};
