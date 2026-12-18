<script>
	import '#lib/styles/widget.scss';

	let voltage = $state(54); // ускоряющее напряжение в Вольтах (20..90 В)
	let detectorAngle = $state(50); // угол детектора в градусах (15..85°)
	let waveMode = $state(true); // true = квантовая волна, false = классические шарики

	const presets = Array(
		{ label: '35 В (нет резонанса)', u: 35, angle: 50 },
		{ label: '54 В (пик на 50°!)', u: 54, angle: 50 },
		{ label: '75 В (сдвиг пика)', u: 75, angle: 42 }
	);

	// Физические константы для никеля (межплоскостное расстояние d = 0.215 нм)
	// Формула де Бройля для нерелятивистских электронов: lambda (нм) = 1.226 / sqrt(U)
	const lambdaNm = $derived(1.226 / Math.sqrt(voltage));
	const dNickel = 0.215; // нм

	// Условие дифракционного максимума Дэвиссона-Джермера: d * sin(theta) = n * lambda
	// При U = 54 В: lambda = 0.167 нм, sin(50°) = 0.766 => d * sin(50°) = 0.165 нм (n = 1)
	function calcIntensity(angleDeg, uVal, isWave) {
		const rad = (angleDeg * Math.PI) / 180;
		const baseScatter = 0.28 + 0.22 * Math.cos(rad * 0.7);
		if (!isWave) {
			return baseScatter;
		}
		const lam = 1.226 / Math.sqrt(uVal);
		const pathDiff = dNickel * Math.sin(rad);
		// Разность фаз между соседними атомными плоскостями
		const phase = (2 * Math.PI * pathDiff) / lam;
		// Интерференционный множитель (решётка из N=4 эффективных слоёв)
		const halfPhase = phase / 2;
		const sinHalf = Math.sin(halfPhase);
		const interference =
			Math.abs(sinHalf) < 1e-4 ? 1 : Math.pow(Math.sin(4 * halfPhase) / (4 * sinHalf), 2);

		// Огибающая ослабления при малых/больших углах
		const envelope = Math.exp(-Math.pow((angleDeg - 50) / 34, 2));
		return Math.min(1, baseScatter * 0.65 + interference * envelope * 0.85);
	}

	const currentSignal = $derived(calcIntensity(detectorAngle, voltage, waveMode));
	const isResonance = $derived(waveMode && currentSignal > 0.78);

	// Координаты детектора на левой схеме (центр кристалла: cx = 165, cy = 148)
	const cx = 165;
	const cy = 148;
	const detRadius = 92;

	const detRad = $derived((detectorAngle * Math.PI) / 180);
	const detX = $derived(cx - Math.sin(detRad) * detRadius);
	const detY = $derived(cy - Math.cos(detRad) * detRadius);

	// Полярная кривая интенсивности справа (центр полярной сетки: px = 415, py = 165)
	const px = 415;
	const py = 165;
	const maxR = 112;

	const polarPath = $derived.by(() => {
		let d = '';
		for (let a = 15; a <= 85; a += 1) {
			const r = calcIntensity(a, voltage, waveMode) * maxR;
			const rad = (a * Math.PI) / 180;
			const x = px - Math.sin(rad) * r;
			const y = py - Math.cos(rad) * r;
			d += a === 15 ? `M ${x.toFixed(1)} ${y.toFixed(1)}` : ` L ${x.toFixed(1)} ${y.toFixed(1)}`;
		}
		return d;
	});

	// Точка текущего положения детектора на полярной диаграмме
	const polarPointX = $derived(px - Math.sin(detRad) * (currentSignal * maxR));
	const polarPointY = $derived(py - Math.cos(detRad) * (currentSignal * maxR));

	// Ряды атомов никеля (3x5 сетка) для отрисовки
	const atomRows = Array(0, 1, 2);
	const atomCols = Array(-2, -1, 0, 1, 2);

	// Волновые фронты падающего пучка (шаг зависит от lambdaNm)
	const waveFronts = $derived.by(() => {
		const step = Math.max(8, Math.round(lambdaNm * 85));
		const arr = Array();
		for (let y = 42; y <= 132; y += step) {
			arr.push(y);
		}
		return arr;
	});

	function setPreset(item) {
		voltage = item.u;
		detectorAngle = item.angle;
		waveMode = true;
	}

	function toggleMode() {
		waveMode = !waveMode;
	}
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Напряжение U:</span>
			<input type="range" min="25" max="85" step="1" bind:value={voltage} />
			<span class="z-widget-label"><b>{voltage} В</b></span>
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Угол θ:</span>
			<input type="range" min="15" max="85" step="1" bind:value={detectorAngle} />
			<span class="z-widget-label"><b>{detectorAngle}°</b></span>
		</div>

		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn"
				class:active={waveMode}
				onclick={toggleMode}
			>
				{waveMode ? '🌊 Волны де Бройля' : '⚪ Шарики Ньютона'}
			</button>
			{#each presets as item}
				<button
					type="button"
					class="z-widget-btn"
					class:active={waveMode && voltage === item.u && detectorAngle === item.angle}
					onclick={() => setPreset(item)}
				>
					{item.label}
				</button>
			{/each}
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 580 250"
			aria-label="Опыт Дэвиссона и Джермера: дифракция электронов на кристалле никеля"
		>
			<!-- Заголовки двух панелей -->
			<text
				x="150"
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.2"
				font-weight="700"
			>
				Установка: пушка и кристалл никеля
			</text>
			<text
				x="415"
				y="18"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.2"
				font-weight="700"
			>
				Полярный график: ток в детекторе
			</text>

			<!-- Разделитель сцен -->
			<line
				x1="286"
				y1="26"
				x2="286"
				y2="218"
				stroke="var(--w-border-control)"
				stroke-width="1"
				stroke-dasharray="3,3"
			/>

			<!-- === ЛЕВАЯ ЧАСТЬ: УСТАНОВКА === -->
			<!-- Электронная пушка -->
			<rect
				x="151"
				y="26"
				width="28"
				height="14"
				rx="3"
				fill="var(--w-bg-card)"
				stroke="var(--w-accent)"
				stroke-width="1.4"
			/>
			<text x="145" y="36" text-anchor="end" fill="var(--w-text-muted)" font-size="7.8">
				пушка ({voltage} В)
			</text>

			<!-- Вертикальный луч электронов -->
			<line
				x1={cx}
				y1="40"
				x2={cx}
				y2="144"
				stroke="var(--w-accent)"
				stroke-width="2"
				opacity="0.35"
			/>

			<!-- Волновые фронты или шарики вдоль луча -->
			{#each waveFronts as wy}
				{#if waveMode}
					<line
						x1={cx - 12}
						y1={wy}
						x2={cx + 12}
						y2={wy}
						stroke="var(--w-accent-cold)"
						stroke-width="1.6"
					/>
				{:else}
					<circle cx={cx} cy={wy} r="2.6" fill="var(--w-accent)" />
				{/if}
			{/each}

			<!-- Подпись длины волны де Бройля -->
			<text x="183" y="88" fill="var(--w-accent-cold)" font-size="8.2" font-weight="700">
				λ = {lambdaNm.toFixed(3)} нм
			</text>

			<!-- Дуга траектории подвижного детектора -->
			<path
				d="M 141 59 A 92 92 0 0 0 73 140"
				fill="none"
				stroke="var(--w-border-control)"
				stroke-width="1"
				stroke-dasharray="3,3"
			/>

			<!-- Рассеянный пучок к детектору -->
			<line
				x1={cx}
				y1={cy}
				x2={detX}
				y2={detY}
				stroke={isResonance ? 'var(--w-accent-ok)' : 'var(--w-accent-cold)'}
				stroke-width={1.2 + currentSignal * 2.5}
				opacity={0.35 + currentSignal * 0.6}
			/>

			<!-- Подвижный детектор (цилиндр Фарадея) -->
			<g transform="translate({detX}, {detY}) rotate({-detectorAngle})">
				<rect
					x="-9"
					y="-12"
					width="18"
					height="14"
					rx="3"
					fill="var(--w-bg-card)"
					stroke={isResonance ? 'var(--w-accent-ok)' : 'var(--w-text-main)'}
					stroke-width="1.6"
				/>
				<text
					y="-16"
					text-anchor="middle"
					fill="var(--w-text-main)"
					font-size="7.8"
					font-weight="700"
				>
					θ={detectorAngle}°
				</text>
			</g>

			<!-- Кристалл никеля (атомная решётка) -->
			<rect
				x="118"
				y="144"
				width="94"
				height="48"
				rx="5"
				fill="rgba(148, 163, 184, 0.1)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>
			{#each atomRows as r}
				{#each atomCols as c}
					<circle
						cx={cx + c * 17}
						cy={155 + r * 14}
						r="4.2"
						fill="var(--w-accent-cold)"
						opacity="0.75"
					/>
				{/each}
			{/each}
			<text x={cx} y="206" text-anchor="middle" fill="var(--w-text-muted)" font-size="8">
				Кристалл никеля (шаг d = 0.215 нм)
			</text>

			<!-- === ПРАВАЯ ЧАСТЬ: ПОЛЯРНАЯ ДИАГРАММА === -->
			<!-- Сетка полярных координат -->
			<line x1={px} y1="45" x2={px} y2={py} stroke="var(--w-border-control)" stroke-width="1" />
			<line x1="298" y1={py} x2={px} y2={py} stroke="var(--w-border-control)" stroke-width="1" />

			<!-- Полуокружности масштаба -->
			<path
				d="M 359 165 A 56 56 0 0 1 415 109"
				fill="none"
				stroke="var(--w-border-control)"
				stroke-width="0.8"
				stroke-dasharray="2,3"
			/>
			<path
				d="M 303 165 A 112 112 0 0 1 415 53"
				fill="none"
				stroke="var(--w-border-control)"
				stroke-width="0.8"
				stroke-dasharray="2,3"
			/>

			<!-- Луч 50° (эталонный пик Дэвиссона-Джермера) -->
			<line
				x1={px}
				y1={py}
				x2={px - Math.sin((50 * Math.PI) / 180) * 116}
				y2={py - Math.cos((50 * Math.PI) / 180) * 116}
				stroke="var(--w-accent)"
				stroke-width="0.9"
				stroke-dasharray="3,2"
				opacity="0.65"
			/>
			<text
				x={px - Math.sin((50 * Math.PI) / 180) * 123}
				y={py - Math.cos((50 * Math.PI) / 180) * 123}
				text-anchor="end"
				fill="var(--w-accent)"
				font-size="7.8"
			>
				50°
			</text>

			<!-- Кривая углового распределения (знаменитая «шишка» при 54 В) -->
			<path
				d={polarPath}
				fill="none"
				stroke={waveMode ? 'var(--w-accent-cold)' : 'var(--w-accent)'}
				stroke-width="2.4"
			/>

			<!-- Текущий луч и точка на кривой -->
			<line
				x1={px}
				y1={py}
				x2={polarPointX}
				y2={polarPointY}
				stroke={isResonance ? 'var(--w-accent-ok)' : 'var(--w-text-muted)'}
				stroke-width="1.2"
			/>
			<circle
				cx={polarPointX}
				cy={polarPointY}
				r="4.8"
				fill={isResonance ? 'var(--w-accent-ok)' : 'var(--w-accent)'}
				stroke="var(--w-bg-stage)"
				stroke-width="1.3"
			/>

			<!-- Индикатор резонанса -->
			<text
				x="415"
				y="192"
				text-anchor="middle"
				fill={isResonance ? 'var(--w-accent-ok)' : 'var(--w-text-muted)'}
				font-size="8.6"
				font-weight="700"
			>
				{isResonance
					? '★ Дифракционный максимум! Волны в фазе'
					: `Интенсивность сигнала: ${Math.round(currentSignal * 100)}%`}
			</text>

			<!-- Нижняя строка -->
			<text x="290" y="236" text-anchor="middle" fill="var(--w-text-dim)" font-size="8">
				Условие Брэгга — Вульфа: d · sin θ = n · λ • При U = 54 В длина волны λ = 0.167 нм даёт острый пик на 50°
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Что произошло в лаборатории:</b> если бы электроны были обычными шариками, график справа оставался бы плавной дугой при любом напряжении. Но при <b>54 В</b> и угле <b>50°</b> на диаграмме вырастает острый «шип» — отражённые от слоёв никеля волны усилили друг друга ровно так, как предсказала формула де Бройля.
		</div>
	</div>
</div>

