<script>
	import '#lib/styles/widget.scss';

	let beta = $state(0.55);
	let gamma = $derived(1 / Math.sqrt(1 - beta * beta));

	const ORIGIN_X = 320;
	const ORIGIN_Y = 215;
	const STEP = 68;

	let minkowski = $derived.by(() => {
		const indices = Array.of(-2, -1, 0, 1, 2);

		// Мировые линии протонов (вертикальные)
		const pLines = indices.map((k, i) => {
			const id = 11 + i * 2;
			const x0 = k * STEP;
			return {
				id,
				x: ORIGIN_X + x0,
				intY: ORIGIN_Y - beta * x0
			};
		});

		// Мировые линии электронов (наклонные: x = x0 + beta * ct)
		const eLines = indices.map((k, i) => {
			const id = 10 + i * 2; // k = 0 -> № 14
			const x0 = k * STEP;
			const yTop = 26;
			const yBottom = 335;
			const ctTop = ORIGIN_Y - yTop;
			const ctBottom = ORIGIN_Y - yBottom;

			const ctInt = beta * x0 * gamma * gamma;
			const xInt = x0 + beta * ctInt;

			return {
				id,
				isObserver: id === 14,
				xTop: ORIGIN_X + x0 + beta * ctTop,
				yTop,
				xBottom: ORIGIN_X + x0 + beta * ctBottom,
				yBottom,
				labX: ORIGIN_X + x0,
				elX: ORIGIN_X + xInt,
				elY: ORIGIN_Y - ctInt
			};
		});

		const span = 290;
		const simLine = {
			x1: ORIGIN_X - span,
			y1: ORIGIN_Y + beta * span,
			x2: ORIGIN_X + span,
			y2: ORIGIN_Y - beta * span
		};

		return { pLines, eLines, simLine };
	});
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Скорость электронов:</span>
			<button class="z-widget-btn" class:active={beta === 0} onclick={() => (beta = 0)}>
				Покой (0)
			</button>
			<button class="z-widget-btn" class:active={beta === 0.5} onclick={() => (beta = 0.5)}>
				0.5 c
			</button>
			<button class="z-widget-btn" class:active={beta === 0.75} onclick={() => (beta = 0.75)}>
				0.75 c
			</button>
		</div>

		<label class="z-widget-group">
			<span class="z-widget-label">v = {(beta * 100).toFixed(0)}% c (γ={gamma.toFixed(2)})</span>
			<input type="range" min="0" max="0.82" step="0.02" bind:value={beta} />
		</label>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 640 360" class="z-widget-svg">
			<!-- Оси Земли -->
			<line x1="24" y1={ORIGIN_Y} x2="616" y2={ORIGIN_Y} stroke="var(--w-border-control)" stroke-width="1.5" />
			<line x1={ORIGIN_X} y1="340" x2={ORIGIN_X} y2="18" stroke="var(--w-border-control)" stroke-width="1.5" />

			<text x="545" y={ORIGIN_Y - 8} fill="var(--w-text-dim)" font-size="11">Провод (x)</text>
			<text x={ORIGIN_X + 8} y="28" fill="var(--w-text-dim)" font-size="11">Время (ct)</text>
			<text x="28" y={ORIGIN_Y - 8} fill="var(--w-text-muted)" font-size="11">«Сейчас» на Земле</text>

			<!-- Мировые линии протонов (тёплый янтарь) -->
			{#each minkowski.pLines as p (p.id)}
				<line
					x1={p.x}
					y1="335"
					x2={p.x}
					y2="26"
					stroke="var(--w-accent)"
					stroke-width="1.75"
					opacity="0.75"
				/>
				<text x={p.x} y="18" fill="var(--w-accent)" font-size="11" font-weight="700" text-anchor="middle">
					{p.id}
				</text>
				<circle cx={p.x} cy={p.intY} r="4.5" fill="var(--w-accent)" />
			{/each}

			<!-- Мировые линии электронов (холодный синий/голубой) -->
			{#each minkowski.eLines as el (el.id)}
				<line
					x1={el.xBottom}
					y1={el.yBottom}
					x2={el.xTop}
					y2={el.yTop}
					stroke="var(--w-accent-cold)"
					stroke-width={el.isObserver ? '3' : '1.75'}
					opacity={el.isObserver ? '1' : '0.75'}
				/>
				<text x={el.xTop} y="18" fill="var(--w-accent-cold)" font-size="11" font-weight="700" text-anchor="middle">
					{el.id}
				</text>

				<!-- Точки в срезе Земли -->
				<circle cx={el.labX} cy={ORIGIN_Y} r="3.5" fill="var(--w-text-dim)" />

				<!-- Точки в срезе электрона № 14 -->
				<circle
					cx={el.elX}
					cy={el.elY}
					r={el.isObserver ? '6' : '4.5'}
					fill="var(--w-accent-cold)"
					stroke="var(--w-bg-stage)"
					stroke-width="1.5"
				/>
			{/each}

			<!-- Наклонная линия одновременности № 14 -->
			<line
				x1={minkowski.simLine.x1}
				y1={minkowski.simLine.y1}
				x2={minkowski.simLine.x2}
				y2={minkowski.simLine.y2}
				stroke="var(--w-text-main)"
				stroke-width="2"
				stroke-dasharray="6 4"
			/>
			<text
				x={minkowski.simLine.x2 - 165}
				y={minkowski.simLine.y2 - 10}
				fill="var(--w-text-main)"
				font-size="11"
				font-weight="700"
			>
				«Сейчас» для электрона № 14
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			При росте скорости <b>v</b> линия «Сейчас» для № 14 наклоняется: синие точки пересечения с
			электронами <b>разъезжаются</b>, а янтарные точки протонов <b>сближаются</b>.
		</span>
	</div>
</div>

<style lang="scss">
	input[type='range'] {
		accent-color: var(--w-accent);
		width: 110px;
		cursor: pointer;
	}
</style>
