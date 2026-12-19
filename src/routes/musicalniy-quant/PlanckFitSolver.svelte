<script>
	import '#lib/styles/widget.scss';

	// Фиксированная температура печи (T = 5000 К)
	const T = 5000;
	const C = 2.99792458e8;

	// Истинные константы Планка и Больцмана (1900 / СИ)
	const H_TRUE = 6.626e-34;
	const K_TRUE = 1.381e-23;

	// Геометрия графика (ось X: длина волны λ от 0.15 до 2.4 мкм)
	const W = 580;
	const H = 250;
	const PAD_L = 52;
	const PAD_R = 20;
	const PAD_T = 24;
	const PAD_B = 38;
	const PLOT_W = W - PAD_L - PAD_R;
	const PLOT_H = H - PAD_T - PAD_B;

	const LAMBDA_MIN = 0.15;
	const LAMBDA_MAX = 2.4;

	// Спектральная плотность энергии u(λ, T) в условных единицах
	function spectralDensity(lambdaUm, hVal, kVal) {
		if (lambdaUm <= 0) return 0;
		const lam = lambdaUm * 1e-6;
		const x = (hVal * C) / (lam * kVal * T);
		if (x > 400) return 0;
		const raw = ((8 * Math.PI * hVal * C) / Math.pow(lam, 5)) * (1 / (Math.exp(x) - 1));
		return raw / 1e6;
	}

	const MAX_Y = spectralDensity(0.5796, H_TRUE, K_TRUE) * 1.45;

	const lamToX = (l) => PAD_L + ((l - LAMBDA_MIN) / (LAMBDA_MAX - LAMBDA_MIN)) * PLOT_W;
	const valToY = (v) => PAD_T + PLOT_H - (Math.min(v, MAX_Y * 1.15) / MAX_Y) * PLOT_H;

	// Улика 1: экспериментальный пик Вина (λ_max = b / T ≈ 0.5796 мкм)
	const WIEN_PEAK_UM = (H_TRUE * C) / (4.965114 * K_TRUE * T) * 1e6;

	// Улика 2: эталонная площадь (полная энергия Стефана — Больцмана ~ k^4 / h^3)
	const TRUE_AREA_FACTOR = Math.pow(K_TRUE, 4) / Math.pow(H_TRUE, 3);

	// Множители подгонки (1.00 = точное значение)
	let hMult = $state(0.75);
	let kMult = $state(1.20);

	const hCur = $derived(H_TRUE * hMult);
	const kCur = $derived(K_TRUE * kMult);

	// Эталонная кривая из шарлоттенбургских таблиц (пунктирный контур)
	const targetCurve = $derived.by(() => {
		const steps = 110;
		const pts = Array();
		for (let i = 0; i <= steps; i += 1) {
			const l = LAMBDA_MIN + (i / steps) * (LAMBDA_MAX - LAMBDA_MIN);
			const x = lamToX(l).toFixed(1);
			const y = valToY(spectralDensity(l, H_TRUE, K_TRUE)).toFixed(1);
			pts.push(`${i === 0 ? 'M' : 'L'}${x},${y}`);
		}
		return pts.join(' ');
	});

	// Текущая теоретическая кривая читателя
	const currentCurve = $derived.by(() => {
		const steps = 110;
		const pts = Array();
		for (let i = 0; i <= steps; i += 1) {
			const l = LAMBDA_MIN + (i / steps) * (LAMBDA_MAX - LAMBDA_MIN);
			const x = lamToX(l).toFixed(1);
			const y = valToY(spectralDensity(l, hCur, kCur)).toFixed(1);
			pts.push(`${i === 0 ? 'M' : 'L'}${x},${y}`);
		}
		return pts.join(' ');
	});

	const currentAreaPath = $derived(
		`${currentCurve} L${lamToX(LAMBDA_MAX).toFixed(1)},${(PAD_T + PLOT_H).toFixed(1)} L${lamToX(LAMBDA_MIN).toFixed(1)},${(PAD_T + PLOT_H).toFixed(1)} Z`
	);

	// Текущий пик λ_max ~ h / k
	const curPeakUm = $derived(WIEN_PEAK_UM * (hMult / kMult));
	const curPeakVal = $derived(spectralDensity(curPeakUm, hCur, kCur));
	const curPeakX = $derived(lamToX(Math.max(LAMBDA_MIN, Math.min(LAMBDA_MAX, curPeakUm))));
	const curPeakY = $derived(valToY(curPeakVal));
	const wienPeakX = lamToX(WIEN_PEAK_UM);

	// Относительные метрики совпадения (100% = точное попадание)
	const ratioHKPct = $derived((hMult / kMult) * 100);
	const areaPct = $derived((Math.pow(kMult, 4) / Math.pow(hMult, 3)) * 100);

	const wienMatched = $derived(Math.abs(ratioHKPct - 100) <= 2.5);
	const stefanMatched = $derived(Math.abs(areaPct - 100) <= 4.0);
	const bothSolved = $derived(wienMatched && stefanMatched);

	const xTicks = Array(0.2, 0.6, 1.0, 1.4, 1.8, 2.2);

	// Шаг 1: фиксируем только отношение h/k по пику Вина (при текущем k)
	function lockWienRatio() {
		hMult = Number(kMult.toFixed(2));
	}

	// Шаг 2: решаем систему целиком (и пик Вина, и площадь Стефана — Больцмана)
	function solveLikePlanck() {
		hMult = 1.0;
		kMult = 1.0;
	}

	function scrambleValues() {
		hMult = 0.72;
		kMult = 1.24;
	}
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<label for="pf-h">
				Порог <b>h</b> = {(hCur * 1e34).toFixed(2)}·10⁻³⁴ Дж·с
			</label>
			<input
				id="pf-h"
				type="range"
				min="0.55"
				max="1.45"
				step="0.01"
				bind:value={hMult}
			/>
		</div>

		<div class="z-widget-group">
			<label for="pf-k">
				Множитель <b>k</b> = {(kCur * 1e23).toFixed(2)}·10⁻²³ Дж/К
			</label>
			<input
				id="pf-k"
				type="range"
				min="0.55"
				max="1.45"
				step="0.01"
				bind:value={kMult}
			/>
		</div>

		<div class="z-widget-group">
			<button type="button" class="z-widget-btn" onclick={lockWienRatio}>
				1. Подогнать пик Вина (h/k)
			</button>
			<button type="button" class="z-widget-btn play-btn" onclick={solveLikePlanck}>
				2. Решить систему как Планк
			</button>
			<button type="button" class="z-widget-btn" onclick={scrambleValues}>
				Сбить настройки
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Подбор постоянных Планка и Больцмана по пику смещения Вина и площади Стефана — Больцмана при температуре 5000 К"
		>
			<defs>
				<linearGradient id="pfAreaFill" x1="0" y1="0" x2="0" y2="1">
					<stop offset="0%" stop-color="#f59e0b" stop-opacity="0.34" />
					<stop offset="100%" stop-color="#f59e0b" stop-opacity="0.03" />
				</linearGradient>

				<clipPath id="pfClip">
					<rect x={PAD_L} y={PAD_T} width={PLOT_W} height={PLOT_H} />
				</clipPath>
			</defs>

			<!-- Сетка и подписи оси X (длина волны λ в мкм) -->
			{#each xTicks as xt}
				<line
					x1={lamToX(xt)}
					y1={PAD_T}
					x2={lamToX(xt)}
					y2={PAD_T + PLOT_H}
					stroke="var(--w-border-subtle)"
					stroke-width="0.8"
				/>
				<text
					x={lamToX(xt)}
					y={PAD_T + PLOT_H + 14}
					text-anchor="middle"
					fill="var(--w-text-dim)"
					font-size="8.5"
				>
					{xt.toFixed(1)}
				</text>
			{/each}

			<!-- Верхняя информационная плашка-индикатор двух уравнений -->
			<text
				x={PAD_L}
				y="15"
				fill={wienMatched ? 'var(--w-success)' : 'var(--w-accent)'}
				font-size="8.5"
				font-weight="700"
			>
				Уравнение 1 (пик Вина, h/k): {ratioHKPct.toFixed(0)}% {wienMatched ? '✓ совпал' : ''}
			</text>

			<text
				x={PAD_L + PLOT_W}
				y="15"
				text-anchor="end"
				fill={stefanMatched ? 'var(--w-success)' : 'var(--w-accent)'}
				font-size="8.5"
				font-weight="700"
			>
				Уравнение 2 (площадь Стефана — Больцмана, k⁴/h³): {areaPct.toFixed(0)}% {stefanMatched ? '✓ совпала' : ''}
			</text>

			<!-- Эталонная вертикальная линия пика Вина из лаборатории -->
			<line
				x1={wienPeakX}
				y1={PAD_T}
				x2={wienPeakX}
				y2={PAD_T + PLOT_H}
				stroke="#38bdf8"
				stroke-width="1.5"
				stroke-dasharray="4,3"
			/>
			<text
				x={wienPeakX + 5}
				y={PAD_T + 14}
				fill="#38bdf8"
				font-size="8"
				font-weight="700"
			>
				Пик Вина из опыта (λₘₐₓ = 0.58 мкм)
			</text>

			<!-- Кривые внутри области построения -->
			<g clip-path="url(#pfClip)">
				<!-- Заливка площади под текущей кривой -->
				<path d={currentAreaPath} fill="url(#pfAreaFill)" />

				<!-- Эталонная кривая из таблиц (пунктир) -->
				<path
					d={targetCurve}
					fill="none"
					stroke="var(--w-text-muted)"
					stroke-width="1.8"
					stroke-dasharray="5,4"
				/>

				<!-- Текущая кривая Планка -->
				<path
					d={currentCurve}
					fill="none"
					stroke={bothSolved ? 'var(--w-success)' : 'var(--w-accent)'}
					stroke-width="2.6"
				/>

				<!-- Текущая вершина горба -->
				<circle
					cx={curPeakX}
					cy={curPeakY}
					r="4.5"
					fill={bothSolved ? 'var(--w-success)' : 'var(--w-accent)'}
					stroke="var(--w-bg-stage)"
					stroke-width="1.4"
				/>
			</g>

			<!-- Рамка графика и подписи осей -->
			<rect
				x={PAD_L}
				y={PAD_T}
				width={PLOT_W}
				height={PLOT_H}
				fill="none"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<text
				x={PAD_L + PLOT_W / 2}
				y={H - 7}
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.8"
			>
				Длина волны λ, мкм (печь нагрета до T = 5000 K)
			</text>

			<text
				x="16"
				y={PAD_T + PLOT_H / 2}
				text-anchor="middle"
				fill="var(--w-text-muted)"
				font-size="8.8"
				transform="rotate(-90, 16, {PAD_T + PLOT_H / 2})"
			>
				Плотность излучения u(λ, T)
			</text>

			<!-- Легенда в правом верхнем углу поля -->
			<line x1="395" y1="54" x2="418" y2="54" stroke="var(--w-text-muted)" stroke-width="1.8" stroke-dasharray="4,3" />
			<text x="424" y="57" fill="var(--w-text-muted)" font-size="8">Опыт (таблицы Курльбаума)</text>

			<line
				x1="395"
				y1="69"
				x2="418"
				y2="69"
				stroke={bothSolved ? 'var(--w-success)' : 'var(--w-accent)'}
				stroke-width="2.5"
			/>
			<text x="424" y="72" fill="var(--w-text-main)" font-size="8">Ваша формула при текущих h и k</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			{#if bothSolved}
				<b>Система решена!</b> И пик Вина (h/k), и полная площадь Стефана — Больцмана (k⁴/h³) совпали с экспериментом — константы h и k зафиксированы однозначно.
			{:else if wienMatched}
				<b>Пик Вина (h/k) на месте, но площадь (k⁴/h³) не сходится.</b> Двигайте оба ползунка в одну сторону (сохраняя отношение h/k), чтобы совместить высоту горба с пунктиром.
			{:else}
				<b>Подберите h и k:</b> голубая черта задаёт отношение h/k (закон Вина), а высота всего горба задаёт комбинацию k⁴/h³ (закон Стефана — Больцмана).
			{/if}
		</div>
	</div>
</div>
