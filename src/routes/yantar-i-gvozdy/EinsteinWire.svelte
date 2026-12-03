<script>
	import { onDestroy } from 'svelte';
	import '#lib/styles/widget.scss';

	// Скорость наблюдателя v в долях от скорости дрейфа электронов v_e:
	// 0.0 — стоим на Земле (провод покоится, электрон летит)
	// 0.5 — промежуточная система отсчёта
	// 1.0 — летим верхом на свободном электроне (электрон покоится, провод несётся влево)
	let frameV = $state(0);
	let time = $state(0);
	let animId = null;

	// Плавная анимация времени для движения частиц
	let lastTime = performance.now();
	function tick(now) {
		const dt = Math.min((now - lastTime) / 1000, 0.05);
		lastTime = now;
		time += dt;
		animId = requestAnimationFrame(tick);
	}
	animId = requestAnimationFrame(tick);

	onDestroy(() => {
		if (animId) cancelAnimationFrame(animId);
	});

	// Расчёт геометрии и сил в выбранной системе отсчёта
	let sim = $derived.by(() => {
		// Усиленный релятивистский коэффициент для наглядной визуализации сжатия
		const betaMax = 0.52;
		const gammaMax = 1 / Math.sqrt(1 - betaMax * betaMax);

		// В системе Земли (frameV = 0) шаг ионов и электронов в проводе одинаков (провод нейтрален)
		const baseSpacing = 34;

		// Шаг положительных ионов: при frameV = 0 максимальный, при frameV = 1 сжимается
		const betaIon = frameV * betaMax;
		const gammaIon = 1 / Math.sqrt(1 - betaIon * betaIon);
		const ionSpacing = baseSpacing / gammaIon;

		// Шаг электронов проводимости: в собственной системе покоя (frameV = 1) шаг равен baseSpacing * gammaMax,
		// а в системе Земли (frameV = 0) он сжат до baseSpacing, чтобы уравновесить ионы
		const betaElec = (1 - frameV) * betaMax;
		const gammaElec = 1 / Math.sqrt(1 - betaElec * betaElec);
		const elecProperSpacing = baseSpacing * gammaMax;
		const elecSpacing = elecProperSpacing / gammaElec;

		// Скорости движения частиц на экране (в условных пикселях/сек)
		const vScale = 48;
		const ionVel = -frameV * vScale; // Ионы едут влево, когда мы летим за электроном
		const elecVel = (1 - frameV) * vScale; // Электроны тока и пробный электрон

		// Сдвиги фаз для периодической отрисовки внутри провода [-195 .. 195]
		const span = 440;
		const ionOffset = (((time * ionVel) % ionSpacing) + ionSpacing) % ionSpacing;
		const elecOffset = (((time * elecVel) % elecSpacing) + elecSpacing) % elecSpacing;

		const ions = [];
		for (let x = -span / 2 + ionOffset; x <= span / 2; x += ionSpacing) {
			if (x >= -192 && x <= 192) ions.push(x);
		}

		const wireElectrons = [];
		for (let x = -span / 2 + elecOffset; x <= span / 2; x += elecSpacing) {
			if (x >= -192 && x <= 192) wireElectrons.push(x);
		}

		// Доли магнитной и электрической сил притяжения (суммарная длина стрелки = 34px)
		// При frameV = 0: F_B = 100%, F_E = 0%
		// При frameV = 1: F_B = 0%,   F_E = 100%
		const totalArrow = 34;
		const magRatio = Math.max(0, 1 - frameV);
		const elecRatio = Math.min(1, frameV);
		const magLen = totalArrow * magRatio;
		const elecLen = totalArrow * elecRatio;

		// Относительная избыточная плотность положительного заряда в проводе (%)
		const netChargePct = Math.round(((1 / ionSpacing - 1 / elecSpacing) / (1 / baseSpacing)) * 100);

		return {
			ions,
			wireElectrons,
			ionVel,
			elecVel,
			magLen,
			elecLen,
			magPct: Math.round(magRatio * 100),
			elecPct: Math.round(elecRatio * 100),
			netChargePct
		};
	});

	function setFrame(v) {
		frameV = v;
	}

	function resetWidget() {
		frameV = 0;
	}
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group" style="flex: 1; min-width: 210px;">
			<span class="z-widget-label">Скорость наблюдателя:</span>
			<input
				class="z-widget-slider"
				type="range"
				min="0"
				max="1"
				step="0.01"
				bind:value={frameV}
				aria-label="Скорость системы отсчёта наблюдателя"
			/>
		</div>

		<div class="z-widget-group">
			<button
				class="z-widget-btn"
				class:active={frameV <= 0.02}
				onclick={() => setFrame(0)}
			>
				На Земле (v = 0)
			</button>
			<button
				class="z-widget-btn"
				class:active={Math.abs(frameV - 0.5) < 0.03}
				onclick={() => setFrame(0.5)}
			>
				Вполсилы
			</button>
			<button
				class="z-widget-btn"
				class:active={frameV >= 0.98}
				onclick={() => setFrame(1)}
			>
				На электроне (v = vₑ)
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="-220 -125 440 245"
			ondblclick={resetWidget}
			role="img"
			aria-label="Переключение системы отсчёта между наземным наблюдателем и летящим электроном"
		>
			<defs>
				<marker id="arrowMag" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="5.5" markerHeight="5.5" orient="auto">
					<path d="M 0 1.5 L 8 5 L 0 8.5 z" fill="var(--w-accent)" />
				</marker>
				<marker id="arrowElec" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="5.5" markerHeight="5.5" orient="auto">
					<path d="M 0 1.5 L 8 5 L 0 8.5 z" fill="var(--w-accent-cold)" />
				</marker>
				<marker id="arrowVel" viewBox="0 0 10 10" refX="7" refY="5" markerWidth="5" markerHeight="5" orient="auto">
					<path d="M 0 1.5 L 8 5 L 0 8.5 z" fill="var(--w-text-muted)" />
				</marker>
			</defs>

			<!-- Статус-панель внутри сцены -->
			<text x="-200" y="-102" fill="var(--w-text-muted)" font-size="10" font-weight="600">
				{frameV <= 0.02
					? 'Система отсчёта Земли: провод неподвижен, электрон летит'
					: frameV >= 0.98
						? 'Система отсчёта электрона: электрон покоится, провод летит мимо'
						: 'Промежуточная система отсчёта: видны обе составляющие'}
			</text>

			<!-- Металлический провод (верхняя полоса) -->
			<rect
				x="-200"
				y="-78"
				width="400"
				height="54"
				rx="6"
				fill={sim.netChargePct > 0
					? `rgba(239, 68, 68, ${(0.04 + (sim.netChargePct / 100) * 0.45).toFixed(2)})`
					: 'rgba(255, 255, 255, 0.025)'}
				stroke={sim.netChargePct > 5 ? 'var(--w-accent-err)' : 'var(--w-border)'}
				stroke-width="1.2"
			/>

			<!-- Индикатор суммарного заряда провода -->
			<text
				x="194"
				y="-84"
				text-anchor="end"
				font-family="var(--w-font-mono)"
				font-size="9.5"
				font-weight="700"
				fill={sim.netChargePct > 0 ? 'var(--w-accent-err)' : 'var(--w-text-muted)'}
			>
				{sim.netChargePct > 0
					? `Заряд провода: +${sim.netChargePct}% (сжатие ионов)`
					: 'Заряд провода: 0 (нейтрален)'}
			</text>

			<!-- Положительные ионы кристаллической решётки (+) -->
			{#each sim.ions as ix (ix)}
				<g transform={`translate(${ix.toFixed(1)}, -61)`}>
					<circle r="7.2" fill="rgba(239, 68, 68, 0.2)" stroke="var(--w-accent-err)" stroke-width="1.2" />
					<text
						x="0"
						y="3.3"
						text-anchor="middle"
						fill="#fca5a5"
						font-family="var(--w-font-mono)"
						font-size="11"
						font-weight="800"
					>
						+
					</text>
				</g>
			{/each}

			<!-- Дрейфующие электроны проводимости в проводе (e-) -->
			{#each sim.wireElectrons as ex (ex)}
				<g transform={`translate(${ex.toFixed(1)}, -39)`}>
					<circle r="6.8" fill="rgba(56, 189, 248, 0.22)" stroke="var(--w-accent-cold)" stroke-width="1.2" />
					<text
						x="0"
						y="3.2"
						text-anchor="middle"
						fill="#bae6fd"
						font-family="var(--w-font-mono)"
						font-size="10.5"
						font-weight="800"
					>
						−
					</text>
				</g>
			{/each}

			<!-- Стрелка направления движения провода (когда наблюдатель летит за электроном) -->
			{#if frameV > 0.05}
				{@const wireArrow = 16 + frameV * 28}
				<line
					x1="0"
					y1="-14"
					x2={-wireArrow}
					y2="-14"
					stroke="var(--w-text-muted)"
					stroke-width="1.4"
					marker-end="url(#arrowVel)"
				/>
				<text x={-wireArrow - 6} y="-11" text-anchor="end" fill="var(--w-text-muted)" font-family="var(--w-font-mono)" font-size="9">
					v_провода
				</text>
			{/if}

			<!-- Пробный свободный электрон внизу -->
			<g transform="translate(0, 58)">
				<!-- Магнитная сила притяжения F_B (янтарная, вверх к проводу) -->
				{#if sim.magLen > 1.5}
					<line
						x1="-8"
						y1="-11"
						x2="-8"
						y2={-11 - sim.magLen}
						stroke="var(--w-accent)"
						stroke-width="2.4"
						marker-end="url(#arrowMag)"
					/>
					<text
						x="-15"
						y={-13 - sim.magLen / 2}
						text-anchor="end"
						fill="var(--w-accent)"
						font-family="var(--w-font-mono)"
						font-size="9.5"
						font-weight="700"
					>
						F_магн ({sim.magPct}%)
					</text>
				{/if}

				<!-- Электрическая сила притяжения F_E (голубая, вверх к проводу) -->
				{#if sim.elecLen > 1.5}
					<line
						x1="8"
						y1="-11"
						x2="8"
						y2={-11 - sim.elecLen}
						stroke="var(--w-accent-cold)"
						stroke-width="2.4"
						marker-end="url(#arrowElec)"
					/>
					<text
						x="15"
						y={-13 - sim.elecLen / 2}
						text-anchor="start"
						fill="var(--w-accent-cold)"
						font-family="var(--w-font-mono)"
						font-size="9.5"
						font-weight="700"
					>
						F_электр ({sim.elecPct}%)
					</text>
				{/if}

				<!-- Вектор скорости самого электрона относительно наблюдателя -->
				{#if frameV < 0.95}
					{@const eArrow = 16 + (1 - frameV) * 28}
					<line
						x1="12"
						y1="0"
						x2={12 + eArrow}
						y2="0"
						stroke="var(--w-text-muted)"
						stroke-width="1.4"
						marker-end="url(#arrowVel)"
					/>
					<text x={18 + eArrow} y="3" text-anchor="start" fill="var(--w-text-muted)" font-family="var(--w-font-mono)" font-size="9">
						v_эл
					</text>
				{:else}
					<text x="16" y="3" text-anchor="start" fill="var(--w-accent-cold)" font-family="var(--w-font-mono)" font-size="9">
						v = 0 (покоится)
					</text>
				{/if}

				<!-- Шарик пробного электрона -->
				<circle r="9.5" fill="var(--w-accent-cold)" stroke="#e0f2fe" stroke-width="1.5" />
				<text
					x="0"
					y="3.5"
					text-anchor="middle"
					fill="#0f172a"
					font-family="var(--w-font-mono)"
					font-size="11"
					font-weight="800"
				>
					e⁻
				</text>
			</g>

			<text x="200" y="108" text-anchor="end" fill="var(--w-text-dim)" font-size="9.5">
				Двигайте ползунок скорости · двойной щелчок возвращает на Землю
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if frameV <= 0.02}
				<b>На Земле:</b> провод нейтрален, но электрон движется — его притягивает чистая <b style="color: var(--w-accent);">магнитная сила</b>.
			{:else if frameV >= 0.98}
				<b>Верхом на электроне:</b> электрон неподвижен (магнитная сила = 0), но ионы в проводе сжаты плотнее — работает чистая <b style="color: var(--w-accent-cold);">электрическая сила</b>.
			{:else}
				<b>Смена точки зрения:</b> суммарное притяжение не меняется, но <b style="color: var(--w-accent);">магнитное</b> и <b style="color: var(--w-accent-cold);">электрическое</b> поля плавно перетекают друг в друга.
			{/if}
		</span>
	</div>
</div>
