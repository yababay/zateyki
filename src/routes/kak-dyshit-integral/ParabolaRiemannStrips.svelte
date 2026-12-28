<script>
	import '#lib/styles/widget.scss';

	const W = 580;
	const H = 264;

	// Основной график параболы слева и индикатор сходимости справа
	const PLOT_X = 52;
	const PLOT_W = 316;
	const PLOT_Y = 34;
	const PLOT_H = 182;

	const BAR_X = 412;
	const BAR_W = 142;

	// Интегрируем y = x² на отрезке от 0 до T = 3 (точная площадь = 3³ / 3 = 9)
	const T = 3;
	const MAX_Y = 9;
	const EXACT_AREA = 9;

	let stripCount = $state(6); // число полосок N (2..60)
	let alignMode = $state('right'); // 'left' | 'mid' | 'right'

	const MODES = Array(
		{ id: 'left', label: 'По левому краю' },
		{ id: 'mid', label: 'По серединке' },
		{ id: 'right', label: 'По правому краю' }
	);

	const toX = (x) => PLOT_X + (x / T) * PLOT_W;
	const toY = (y) => PLOT_Y + PLOT_H - (y / MAX_Y) * PLOT_H;

	// Сетка осей графика параболы
	const yTicks = Array(0, 3, 6, 9);
	const yGrid = Array();
	for (let i = 0; i < yTicks.length; i += 1) {
		yGrid.push({ val: yTicks[i], y: toY(yTicks[i]) });
	}

	const xTicks = Array(0, 1, 2, 3);
	const xGrid = Array();
	for (let i = 0; i < xTicks.length; i += 1) {
		xGrid.push({ val: xTicks[i], x: toX(xTicks[i]) });
	}

	// Плавная кривая истинной параболы y = x² (60 точек)
	const curvePts = $derived.by(() => {
		let pts = '';
		const total = 60;
		for (let i = 0; i <= total; i += 1) {
			const x = (i / total) * T;
			const y = x * x;
			pts += `${toX(x).toFixed(1)},${toY(y).toFixed(1)} `;
		}
		return pts.trim();
	});

	// Расчёт всех N стеклянных полосок и интегральной суммы S_N
	const riemannData = $derived.by(() => {
		const dx = T / stripCount;
		const strips = Array();
		let sumArea = 0;

		for (let i = 0; i < stripCount; i += 1) {
			const xLeft = i * dx;
			const xRight = (i + 1) * dx;
			let sampleX = xRight;

			if (alignMode === 'left') {
				sampleX = xLeft;
			} else if (alignMode === 'mid') {
				sampleX = (xLeft + xRight) * 0.5;
			}

			const hVal = sampleX * sampleX;
			sumArea += hVal * dx;

			const px = toX(xLeft);
			const pw = Math.max(1, toX(xRight) - px);
			const py = toY(hVal);
			const ph = Math.max(0, toY(0) - py);

			strips.push({
				x: px,
				y: py,
				w: pw,
				h: ph
			});
		}

		const diff = sumArea - EXACT_AREA;
		const errPct = (Math.abs(diff) / EXACT_AREA) * 100;

		// Высота столбика сравнения справа (шкала от 0 до 14)
		const maxBarVal = 14;
		const toBarY = (val) => PLOT_Y + PLOT_H - (Math.min(maxBarVal, val) / maxBarVal) * PLOT_H;

		return {
			dx,
			strips,
			sumArea,
			diff,
			errPct,
			exactY: toBarY(EXACT_AREA),
			approxY: toBarY(sumArea),
			baseY: toBarY(0)
		};
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Число полосок N: <b>{stripCount}</b> (шаг Δx = {riemannData.dx.toFixed(2)})</span>
			<input type="range" min="2" max="60" step="1" bind:value={stripCount} />
		</div>

		<div class="z-widget-group">
			{#each MODES as m}
				<button
					type="button"
					class="z-widget-btn"
					class:active={alignMode === m.id}
					onclick={() => (alignMode = m.id)}
				>
					{m.label}
				</button>
			{/each}
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Приближение площади под параболой y = x² с помощью N прямоугольных полосок"
		>
			<!-- ЛЕВЫЙ БЛОК: ПАРАБОЛА И СТЕКЛЯННЫЕ ПОЛОСКИ -->
			<text
				x={PLOT_X + PLOT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				Остекление параболы y = x² на отрезке [0, 3]
			</text>

			<rect
				x={PLOT_X}
				y={PLOT_Y}
				width={PLOT_W}
				height={PLOT_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			{#each yGrid as yg}
				<line
					x1={PLOT_X}
					y1={yg.y}
					x2={PLOT_X + PLOT_W}
					y2={yg.y}
					stroke="var(--w-border-subtle)"
					stroke-width="1"
				/>
				<text
					x={PLOT_X - 6}
					y={yg.y + 3}
					text-anchor="end"
					fill="var(--w-text-dim)"
					font-size="8"
				>
					{yg.val}
				</text>
			{/each}

			{#each xGrid as xg}
				<line
					x1={xg.x}
					y1={PLOT_Y}
					x2={xg.x}
					y2={PLOT_Y + PLOT_H}
					stroke="var(--w-border-subtle)"
					stroke-width="1"
				/>
				<text
					x={xg.x}
					y={PLOT_Y + PLOT_H + 13}
					text-anchor="middle"
					fill="var(--w-text-dim)"
					font-size="8"
				>
					{xg.val}
				</text>
			{/each}

			<text
				x={PLOT_X - 24}
				y={PLOT_Y + PLOT_H / 2}
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
				transform="rotate(-90, {PLOT_X - 24}, {PLOT_Y + PLOT_H / 2})"
			>
				Высота y = x²
			</text>

			<!-- Стеклянные полоски (прямоугольники интегральной суммы) -->
			{#each riemannData.strips as st}
				<rect
					x={st.x}
					y={st.y}
					width={st.w}
					height={st.h}
					fill="#38bdf8"
					fill-opacity="0.22"
					stroke="#38bdf8"
					stroke-width={stripCount > 30 ? '0.5' : '1'}
				/>
			{/each}

			<!-- Истинная парабола поверх полосок -->
			<polyline
				points={curvePts}
				fill="none"
				stroke="var(--w-accent)"
				stroke-width="2.6"
			/>

			<text
				x={PLOT_X + PLOT_W / 2}
				y="246"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				Мелкость разбиения (ширина полоски): Δx = 3 / {stripCount} = {riemannData.dx.toFixed(3)}
			</text>

			<!-- ПРАВЫЙ БЛОК: СРАВНЕНИЕ СУММЫ ПОЛОСОК С ПРЕДЕЛОМ T³/3 = 9 -->
			<text
				x={BAR_X + BAR_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				Сходимость к пределу
			</text>

			<rect
				x={BAR_X}
				y={PLOT_Y}
				width={BAR_W}
				height={PLOT_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<!-- Столбик 1: Интегральная сумма S_N -->
			<rect
				x={BAR_X + 20}
				y={riemannData.approxY}
				width="38"
				height={riemannData.baseY - riemannData.approxY}
				fill="#38bdf8"
				fill-opacity="0.32"
				stroke="#38bdf8"
				stroke-width="1.3"
			/>
			<text
				x={BAR_X + 39}
				y={riemannData.approxY - 5}
				text-anchor="middle"
				fill="#38bdf8"
				font-size="8.5"
				font-weight="700"
			>
				{riemannData.sumArea.toFixed(2)}
			</text>
			<text
				x={BAR_X + 39}
				y={PLOT_Y + PLOT_H + 13}
				text-anchor="middle"
				fill="var(--w-text-dim)"
				font-size="7.8"
			>
				Сумма Sₙ
			</text>

			<!-- Столбик 2: Точный интеграл T³/3 = 9 -->
			<rect
				x={BAR_X + 82}
				y={riemannData.exactY}
				width="38"
				height={riemannData.baseY - riemannData.exactY}
				fill="var(--w-accent)"
				fill-opacity="0.32"
				stroke="var(--w-accent)"
				stroke-width="1.3"
			/>
			<text
				x={BAR_X + 101}
				y={riemannData.exactY - 5}
				text-anchor="middle"
				fill="var(--w-accent)"
				font-size="8.5"
				font-weight="700"
			>
				9.00
			</text>
			<text
				x={BAR_X + 101}
				y={PLOT_Y + PLOT_H + 13}
				text-anchor="middle"
				fill="var(--w-text-dim)"
				font-size="7.8"
			>
				Предел 3³/3
			</text>

			<!-- Пунктирный уровень истинного предела -->
			<line
				x1={BAR_X}
				y1={riemannData.exactY}
				x2={BAR_X + BAR_W}
				y2={riemannData.exactY}
				stroke="var(--w-accent)"
				stroke-width="1.2"
				stroke-dasharray="3,2"
			/>

			<text
				x={BAR_X + BAR_W / 2}
				y="246"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				Погрешность: {riemannData.errPct.toFixed(1)}%
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Предел в действии:</b> при <b>N = {stripCount}</b> полосках сумма площадей стекла равна <b>{riemannData.sumArea.toFixed(2)}</b>, а точный интеграл $\int_0^3 x^2\,dx = \frac{3^3}{3} = \mathbf{9.00}$. Попробуйте переключить нарезку <b>«По серединке»</b>: погрешность станет меньше 1% уже при 6 полосках!
		</div>
	</div>
</div>
