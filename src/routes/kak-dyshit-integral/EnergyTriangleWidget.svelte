<script>
	import '#lib/styles/widget.scss';

	const W = 580;
	const H = 256;

	const LEFT_X = 52;
	const LEFT_W = 220;
	const RIGHT_X = 332;
	const RIGHT_W = 224;

	const PLOT_Y = 34;
	const PLOT_H = 176;

	// Три физических режима с одинаковой математической структурой: y = coeff * x, S = coeff * x² / 2
	const MODES = Array(
		{
			id: 'spring',
			label: 'Пружина: k·x² / 2',
			xName: 'Растяжение x',
			xUnit: 'м',
			xMax: 1.0,
			xStep: 0.1,
			xDefault: 0.6,
			yName: 'Сила F',
			yUnit: 'Н',
			yMax: 100,
			cName: 'Жёсткость k',
			cUnit: 'Н/м',
			cMin: 20,
			cMax: 100,
			cStep: 10,
			cDefault: 80,
			eName: 'Энергия Eₚ',
			eUnit: 'Дж',
			eMax: 50,
			formulaText: 'Eₚ = ∫ k·x dx = k·x² / 2'
		},
		{
			id: 'kinetic',
			label: 'Разгон: m·v² / 2',
			xName: 'Скорость v',
			xUnit: 'м/с',
			xMax: 10,
			xStep: 1,
			xDefault: 6,
			yName: 'Импульс p',
			yUnit: 'кг·м/с',
			yMax: 100,
			cName: 'Масса m',
			cUnit: 'кг',
			cMin: 2,
			cMax: 10,
			cStep: 1,
			cDefault: 8,
			eName: 'Энергия Eₖ',
			eUnit: 'Дж',
			eMax: 500,
			formulaText: 'Eₖ = ∫ m·v dv = m·v² / 2'
		},
		{
			id: 'motion',
			label: 'Путь: a·t² / 2',
			xName: 'Время t',
			xUnit: 'ч',
			xMax: 1.0,
			xStep: 0.1,
			xDefault: 0.8,
			yName: 'Скорость v',
			yUnit: 'км/ч',
			yMax: 10,
			cName: 'Ускорение a',
			cUnit: 'км/ч²',
			cMin: 2,
			cMax: 10,
			cStep: 1,
			cDefault: 8,
			eName: 'Путь s',
			eUnit: 'км',
			eMax: 5,
			formulaText: 's = ∫ a·t dt = a·t² / 2'
		}
	);

	let modeIndex = $state(0);
	let coeff = $state(80);
	let xVal = $state(0.6);

	const activeMode = $derived(MODES[modeIndex]);

	function switchMode(idx) {
		modeIndex = idx;
		coeff = MODES[idx].cDefault;
		xVal = MODES[idx].xDefault;
	}

	// Вычисляемые величины: высота треугольника y = coeff * xVal, площадь S = 0.5 * coeff * xVal²
	const yVal = $derived(coeff * xVal);
	const areaVal = $derived(0.5 * coeff * xVal * xVal);

	// Геометрия левого графика: наклонная прямая y = coeff * x и треугольник площади
	const triGeom = $derived.by(() => {
		const m = activeMode;
		const toX = (x) => LEFT_X + (x / m.xMax) * LEFT_W;
		const toY = (y) => PLOT_Y + PLOT_H - (y / m.yMax) * PLOT_H;

		const x0 = toX(0);
		const y0 = toY(0);
		const xEnd = toX(m.xMax);
		const yEnd = toY(coeff * m.xMax);

		const xCur = toX(xVal);
		const yCur = toY(yVal);
		const baseY = toY(0);

		const polyPoints = `${x0.toFixed(1)},${baseY.toFixed(1)} ${xCur.toFixed(1)},${yCur.toFixed(1)} ${xCur.toFixed(1)},${baseY.toFixed(1)}`;

		const yGrid = Array();
		const stepsY = 4;
		for (let i = 0; i <= stepsY; i += 1) {
			const val = (m.yMax / stepsY) * i;
			yGrid.push({ val: Number(val.toFixed(1)), y: toY(val) });
		}

		const xGrid = Array();
		const stepsX = 5;
		for (let i = 0; i <= stepsX; i += 1) {
			const val = (m.xMax / stepsX) * i;
			xGrid.push({ val: m.xMax === 1 ? val.toFixed(1) : val.toFixed(0), x: toX(val) });
		}

		return {
			x0,
			y0,
			xEnd,
			yEnd,
			xCur,
			yCur,
			baseY,
			polyPoints,
			yGrid,
			xGrid
		};
	});

	// Геометрия правого графика: парабола первообразной E(x) = coeff * x² / 2
	const paraGeom = $derived.by(() => {
		const m = activeMode;
		const toX = (x) => RIGHT_X + (x / m.xMax) * RIGHT_W;
		const toY = (e) => PLOT_Y + PLOT_H - (e / m.eMax) * PLOT_H;

		let pts = '';
		const total = 40;
		for (let i = 0; i <= total; i += 1) {
			const x = (i / total) * m.xMax;
			const e = 0.5 * coeff * x * x;
			pts += `${toX(x).toFixed(1)},${toY(e).toFixed(1)} `;
		}

		const yGrid = Array();
		const stepsY = 4;
		for (let i = 0; i <= stepsY; i += 1) {
			const val = (m.eMax / stepsY) * i;
			yGrid.push({ val: Number(val.toFixed(1)), y: toY(val) });
		}

		const xGrid = Array();
		const stepsX = 5;
		for (let i = 0; i <= stepsX; i += 1) {
			const val = (m.xMax / stepsX) * i;
			xGrid.push({ val: m.xMax === 1 ? val.toFixed(1) : val.toFixed(0), x: toX(val) });
		}

		return {
			pts: pts.trim(),
			xCur: toX(xVal),
			yCur: toY(areaVal),
			baseY: toY(0),
			yGrid,
			xGrid
		};
	});
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			{#each MODES as m, idx}
				<button
					type="button"
					class="z-widget-btn"
					class:active={modeIndex === idx}
					onclick={() => switchMode(idx)}
				>
					{m.label}
				</button>
			{/each}
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">{activeMode.cName}: <b>{coeff} {activeMode.cUnit}</b></span>
			<input
				type="range"
				min={activeMode.cMin}
				max={activeMode.cMax}
				step={activeMode.cStep}
				bind:value={coeff}
			/>
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">{activeMode.xName}: <b>{activeMode.xMax === 1 ? xVal.toFixed(1) : xVal} {activeMode.xUnit}</b></span>
			<input
				type="range"
				min={activeMode.xStep}
				max={activeMode.xMax}
				step={activeMode.xStep}
				bind:value={xVal}
			/>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Сравнение площади треугольника под линейной зависимостью и параболы энергии"
		>
			<!-- ЛЕВЫЙ ГРАФИК: ТРЕУГОЛЬНИК ПЛОЩАДИ -->
			<text
				x={LEFT_X + LEFT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				1. Треугольник под прямой: {activeMode.yName}
			</text>

			<rect
				x={LEFT_X}
				y={PLOT_Y}
				width={LEFT_W}
				height={PLOT_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			{#each triGeom.yGrid as yg}
				<line
					x1={LEFT_X}
					y1={yg.y}
					x2={LEFT_X + LEFT_W}
					y2={yg.y}
					stroke="var(--w-border-subtle)"
					stroke-width="1"
				/>
				<text
					x={LEFT_X - 5}
					y={yg.y + 3}
					text-anchor="end"
					fill="var(--w-text-dim)"
					font-size="7.8"
				>
					{yg.val}
				</text>
			{/each}

			{#each triGeom.xGrid as xg}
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
					font-size="7.8"
				>
					{xg.val}
				</text>
			{/each}

			<text
				x={LEFT_X - 28}
				y={PLOT_Y + PLOT_H / 2}
				text-anchor="middle"
				fill="#38bdf8"
				font-size="8"
				transform="rotate(-90, {LEFT_X - 28}, {PLOT_Y + PLOT_H / 2})"
			>
				{activeMode.yName} ({activeMode.yUnit})
			</text>

			<!-- Закрашенный треугольник -->
			<polygon
				points={triGeom.polyPoints}
				fill="var(--w-accent)"
				fill-opacity="0.24"
				stroke="var(--w-accent)"
				stroke-width="1.2"
				stroke-dasharray="3,2"
			/>

			<!-- Наклонная прямая -->
			<line
				x1={triGeom.x0}
				y1={triGeom.y0}
				x2={triGeom.xEnd}
				y2={triGeom.yEnd}
				stroke="#38bdf8"
				stroke-width="2.6"
			/>

			<circle
				cx={triGeom.xCur}
				cy={triGeom.yCur}
				r="4"
				fill="#38bdf8"
				stroke="var(--w-bg-stage)"
				stroke-width="1.3"
			/>

			<text
				x={LEFT_X + LEFT_W / 2}
				y="242"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				Площадь = ½ × {activeMode.xMax === 1 ? xVal.toFixed(1) : xVal} × {yVal.toFixed(1)} = {areaVal.toFixed(2)} {activeMode.eUnit}
			</text>

			<!-- ПРАВЫЙ ГРАФИК: ПАРАБОЛА ПЕРВООБРАЗНОЙ -->
			<text
				x={RIGHT_X + RIGHT_W / 2}
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				2. Первообразная: {activeMode.formulaText}
			</text>

			<rect
				x={RIGHT_X}
				y={PLOT_Y}
				width={RIGHT_W}
				height={PLOT_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			{#each paraGeom.yGrid as yg}
				<line
					x1={RIGHT_X}
					y1={yg.y}
					x2={RIGHT_X + RIGHT_W}
					y2={yg.y}
					stroke="var(--w-border-subtle)"
					stroke-width="1"
				/>
				<text
					x={RIGHT_X - 5}
					y={yg.y + 3}
					text-anchor="end"
					fill="var(--w-text-dim)"
					font-size="7.8"
				>
					{yg.val}
				</text>
			{/each}

			{#each paraGeom.xGrid as xg}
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
					font-size="7.8"
				>
					{xg.val}
				</text>
			{/each}

			<text
				x={RIGHT_X - 28}
				y={PLOT_Y + PLOT_H / 2}
				text-anchor="middle"
				fill="var(--w-accent)"
				font-size="8"
				transform="rotate(-90, {RIGHT_X - 28}, {PLOT_Y + PLOT_H / 2})"
			>
				{activeMode.eName} ({activeMode.eUnit})
			</text>

			<!-- Парабола энергии / пути -->
			<polyline
				points={paraGeom.pts}
				fill="none"
				stroke="var(--w-accent)"
				stroke-width="2.6"
			/>

			<line
				x1={paraGeom.xCur}
				y1={paraGeom.yCur}
				x2={paraGeom.xCur}
				y2={paraGeom.baseY}
				stroke="var(--w-text-muted)"
				stroke-width="1.1"
				stroke-dasharray="2,2"
			/>

			<circle
				cx={paraGeom.xCur}
				cy={paraGeom.yCur}
				r="4.5"
				fill="var(--w-accent)"
				stroke="var(--w-bg-stage)"
				stroke-width="1.3"
			/>

			<text
				x={RIGHT_X + RIGHT_W / 2}
				y="242"
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.2"
			>
				Высота параболы: {activeMode.eName} = {areaVal.toFixed(2)} {activeMode.eUnit}
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Единый механизм природы:</b> переключайте вкладки выше и убедитесь, что растяжение пружины (kx^2/2), разгон тела (mv^2/2) и равноускоренное движение (at^2/2) описываются <b>одной и той же картинкой</b> — треугольником под наклонной прямой, который порождает параболу!
		</div>
	</div>
</div>
