<script>
	import '#lib/styles/widget.scss';

	// Геометрия общего SVG-холста
	const W = 580;
	const H = 256;

	// Геометрия левой части (маятник)
	const PIVOT_X = 115;
	const PIVOT_Y = 38;
	const ROD_LEN = 148;
	const G_OVER_L = 4.0; // ω₀² = g / l = 4 => ω₀ = 2 рад/с
	const OMEGA_0 = 2.0;

	// Геометрия правой части: фазовая плоскость (q = φ, p = p_φ)
	const PHASE_X = 248;
	const PHASE_Y = 28;
	const PHASE_W = 314;
	const PHASE_H = 192;
	const CENTER_X = PHASE_X + PHASE_W / 2;
	const CENTER_Y = PHASE_Y + PHASE_H / 2;

	// Масштаб осей фазовой плоскости
	const MAX_PHI_DEG = 95;
	const MAX_PHI_RAD = (MAX_PHI_DEG * Math.PI) / 180;
	const PX_PER_RAD = (PHASE_W / 2 - 14) / MAX_PHI_RAD;

	// Максимальный импульс при 85°: p_max = sqrt(2 * G_OVER_L * (1 - cos(85°)))
	const MAX_P_SCALE = Math.sqrt(2 * G_OVER_L * (1 - Math.cos((85 * Math.PI) / 180))) * 1.15;
	const PX_PER_P = (PHASE_H / 2 - 14) / MAX_P_SCALE;

	// Состояние управления
	let ampDeg = $state(48);
	let playing = $state(true);
	let time = $state(0);
	let showFlow = $state(true);
	let showLiouville = $state(false);

	const PRESETS = Array(
		{ label: 'Малый (25°)', deg: 25 },
		{ label: 'Средний (48°)', deg: 48 },
		{ label: 'Размашистый (72°)', deg: 72 }
	);

	// Анимация колебаний
	$effect(() => {
		if (!playing) return;
		const timer = setInterval(() => {
			time += 0.035;
		}, 30);
		return () => clearInterval(timer);
	});

	// Расчёт состояния маятника по времени и амплитуде
	function calcState(tVal, ampRadians) {
		const totalH = G_OVER_L * (1 - Math.cos(ampRadians));
		const phi = ampRadians * Math.cos(OMEGA_0 * tVal);
		const u = G_OVER_L * (1 - Math.cos(phi));
		const tKin = Math.max(0, totalH - u);
		const dir = -Math.sin(OMEGA_0 * tVal) >= 0 ? 1 : -1;
		// В единицах m·l² = 1 обобщённый импульс p равен угловой скорости
		const p = dir * Math.sqrt(2 * tKin);
		return {
			phi,
			p,
			T: tKin,
			U: u,
			H: totalH
		};
	}

	function toPhaseX(phi) {
		return CENTER_X + phi * PX_PER_RAD;
	}

	function toPhaseY(p) {
		return CENTER_Y - p * PX_PER_P;
	}

	// Построение замкнутого контура постоянной энергии H(q, p) = const
	function buildEnergyLoop(ampRadians) {
		const steps = 100;
		const pts = Array();
		for (let i = 0; i <= steps; i += 1) {
			const phase = (i / steps) * Math.PI * 2;
			const st = calcState(phase / OMEGA_0, ampRadians);
			const px = toPhaseX(st.phi);
			const py = toPhaseY(st.p);
			pts.push(`${i === 0 ? 'M' : 'L'}${px.toFixed(1)},${py.toFixed(1)}`);
		}
		return `${pts.join(' ')} Z`;
	}

	const ampRad = $derived((ampDeg * Math.PI) / 180);
	const cur = $derived(calcState(time, ampRad));

	// Координаты груза маятника на левой панели
	const bobX = $derived(PIVOT_X + ROD_LEN * Math.sin(cur.phi));
	const bobY = $derived(PIVOT_Y + ROD_LEN * Math.cos(cur.phi));
	const lowestY = PIVOT_Y + ROD_LEN;

	// Вектор импульса p (касательно к дуге маятника)
	const impulseArrow = $derived.by(() => {
		const scale = 22;
		const vx = cur.p * Math.cos(cur.phi) * scale;
		const vy = -cur.p * Math.sin(cur.phi) * scale;
		return {
			x2: bobX + vx,
			y2: bobY + vy,
			visible: Math.abs(cur.p) > 0.08
		};
	});

	// Фоновые изолинии гамильтониана H = const (энергетический рельеф)
	const isoContours = $derived.by(() => {
		const levelsDeg = Array(18, 34, 50, 66, 82);
		const list = Array();
		for (let i = 0; i < levelsDeg.length; i += 1) {
			const deg = levelsDeg[i];
			const rad = (deg * Math.PI) / 180;
			const hVal = G_OVER_L * (1 - Math.cos(rad));
			list.push({
				deg,
				hVal,
				d: buildEnergyLoop(rad)
			});
		}
		return list;
	});

	// Активная орбита текущего гамильтониана H
	const activeLoopPath = $derived(buildEnergyLoop(ampRad));

	// Сетка стрелок фазового потока (канонические уравнения Гамильтона)
	const flowVectors = $derived.by(() => {
		const arrows = Array();
		const cols = 9;
		const rows = 5;
		for (let ix = 0; ix < cols; ix += 1) {
			const phi = -MAX_PHI_RAD * 0.84 + (ix / (cols - 1)) * (MAX_PHI_RAD * 1.68);
			for (let iy = 0; iy < rows; iy += 1) {
				const p = -MAX_P_SCALE * 0.78 + (iy / (rows - 1)) * (MAX_P_SCALE * 1.56);
				// Канонические уравнения: dq/dt = p, dp/dt = -(g/l) * sin(q)
				const dq = p;
				const dp = -G_OVER_L * Math.sin(phi);
				const len = Math.sqrt(dq * dq + dp * dp);
				if (len < 0.05) continue;

				const sx = toPhaseX(phi);
				const sy = toPhaseY(p);
				const normX = (dq / len) * 9.5;
				const normY = -(dp / len) * 9.5;
				arrows.push({
					x1: sx - normX * 0.5,
					y1: sy - normY * 0.5,
					x2: sx + normX * 0.5,
					y2: sy + normY * 0.5
				});
			}
		}
		return arrows;
	});

	// «Капля Лиувилля»: 8 точек вокруг текущего состояния с небольшим разбросом по амплитуде и фазе
	const liouvillePatch = $derived.by(() => {
		const offsets = Array(
			{ dAmp: -0.075, dPhase: -0.14 },
			{ dAmp: 0.0, dPhase: -0.16 },
			{ dAmp: 0.075, dPhase: -0.14 },
			{ dAmp: 0.085, dPhase: 0.0 },
			{ dAmp: 0.075, dPhase: 0.14 },
			{ dAmp: 0.0, dPhase: 0.16 },
			{ dAmp: -0.075, dPhase: 0.14 },
			{ dAmp: -0.085, dPhase: 0.0 }
		);
		const pts = Array();
		const polyCoords = Array();
		for (let i = 0; i < offsets.length; i += 1) {
			const off = offsets[i];
			const a = Math.max(0.08, ampRad + off.dAmp);
			const st = calcState(time + off.dPhase / OMEGA_0, a);
			const x = toPhaseX(st.phi);
			const y = toPhaseY(st.p);
			pts.push({ x, y });
			polyCoords.push(`${x.toFixed(1)},${y.toFixed(1)}`);
		}
		return {
			points: pts,
			polygon: polyCoords.join(' ')
		};
	});

	// Текущая точка состояния на фазовой плоскости
	const statePx = $derived(toPhaseX(cur.phi));
	const statePy = $derived(toPhaseY(cur.p));

	// Вектор мгновенного движения точки в фазовом пространстве
	const phaseTangent = $derived.by(() => {
		const dq = cur.p;
		const dp = -G_OVER_L * Math.sin(cur.phi);
		const len = Math.sqrt(dq * dq + dp * dp);
		if (len < 0.05) return { x2: statePx, y2: statePy, visible: false };
		const nx = (dq / len) * 20;
		const ny = -(dp / len) * 20;
		return {
			x2: statePx + nx,
			y2: statePy + ny,
			visible: true
		};
	});

	function setPreset(deg) {
		ampDeg = deg;
	}

	function jumpToBottom() {
		playing = false;
		time = Math.PI / (2 * OMEGA_0);
	}

	function jumpToPeak() {
		playing = false;
		time = 0;
	}
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button
				type="button"
				class="z-widget-btn play-btn"
				onclick={() => (playing = !playing)}
			>
				{playing ? '⏸ Пауза' : '▶ Пуск'}
			</button>
			<button type="button" class="z-widget-btn" onclick={jumpToBottom}>
				Нижняя точка (p max)
			</button>
			<button type="button" class="z-widget-btn" onclick={jumpToPeak}>
				Крайняя точка (q max)
			</button>
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Уровень H:</span>
			{#each PRESETS as p}
				<button
					type="button"
					class="z-widget-btn"
					class:active={ampDeg === p.deg}
					onclick={() => setPreset(p.deg)}
				>
					{p.label}
				</button>
			{/each}
		</div>

		<div class="z-widget-group">
			<label class="z-widget-check">
				<input type="checkbox" bind:checked={showFlow} />
				<span>Поток Гамильтона</span>
			</label>
			<label class="z-widget-check cold">
				<input type="checkbox" bind:checked={showLiouville} />
				<span>Капля Лиувилля</span>
			</label>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Фазовый портрет маятника (q, p), изолинии гамильтониана H и теорема Лиувилля"
		>
			<defs>
				<marker
					id="hamImpArrow"
					markerWidth="6"
					markerHeight="6"
					refX="5"
					refY="3"
					orient="auto"
				>
					<path d="M0,0 L6,3 L0,6 Z" fill="#38bdf8" />
				</marker>
				<marker
					id="hamFlowArrow"
					markerWidth="5"
					markerHeight="5"
					refX="4"
					refY="2.5"
					orient="auto"
				>
					<path d="M0,0 L5,2.5 L0,5 Z" fill="var(--w-text-dim)" />
				</marker>
				<marker
					id="hamStateArrow"
					markerWidth="6"
					markerHeight="6"
					refX="5"
					refY="3"
					orient="auto"
				>
					<path d="M0,0 L6,3 L0,6 Z" fill="var(--w-accent)" />
				</marker>
			</defs>

			<!-- Заголовки панелей -->
			<text
				x={PIVOT_X}
				y="16"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9"
				font-weight="700"
			>
				Реальный маятник в цеху
			</text>

			<text
				x={PHASE_X + PHASE_W / 2}
				y="16"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9"
				font-weight="700"
			>
				Фазовое пространство Гамильтона (q, p)
			</text>

			<!-- ЛЕВАЯ ЧАСТЬ: МАЯТНИК -->
			<line
				x1={PIVOT_X - 42}
				y1={PIVOT_Y}
				x2={PIVOT_X + 42}
				y2={PIVOT_Y}
				stroke="var(--w-border-control)"
				stroke-width="3"
				stroke-linecap="round"
			/>

			<line
				x1={PIVOT_X}
				y1={PIVOT_Y}
				x2={PIVOT_X}
				y2={lowestY + 14}
				stroke="var(--w-border-subtle)"
				stroke-width="1"
				stroke-dasharray="3,3"
			/>

			<!-- Индикатор высоты подъёма (U) -->
			{#if lowestY - bobY > 2}
				<line
					x1="46"
					y1={bobY}
					x2={bobX}
					y2={bobY}
					stroke="#a855f7"
					stroke-width="0.9"
					stroke-dasharray="2,2"
				/>
				<line
					x1="46"
					y1={bobY}
					x2="46"
					y2={lowestY}
					stroke="#a855f7"
					stroke-width="2"
				/>
				<text
					x="42"
					y={(bobY + lowestY) / 2 + 3}
					text-anchor="end"
					fill="#a855f7"
					font-size="7.5"
					font-weight="700"
				>
					U(q)
				</text>
			{/if}

			<line
				x1="28"
				y1={lowestY}
				x2="205"
				y2={lowestY}
				stroke="var(--w-border-subtle)"
				stroke-width="1"
			/>

			<!-- Стержень и шарнир -->
			<line
				x1={PIVOT_X}
				y1={PIVOT_Y}
				x2={bobX}
				y2={bobY}
				stroke="var(--w-text-muted)"
				stroke-width="2"
			/>
			<circle cx={PIVOT_X} cy={PIVOT_Y} r="4" fill="var(--w-accent)" />

			<!-- Вектор импульса p -->
			{#if impulseArrow.visible}
				<line
					x1={bobX}
					y1={bobY}
					x2={impulseArrow.x2}
					y2={impulseArrow.y2}
					stroke="#38bdf8"
					stroke-width="2"
					marker-end="url(#hamImpArrow)"
				/>
			{/if}

			<!-- Груз -->
			<circle
				cx={bobX}
				cy={bobY}
				r="11"
				fill="var(--w-accent)"
				stroke="var(--w-bg-stage)"
				stroke-width="2"
			/>

			<!-- Показания «счётчика энергетика» -->
			<text x={PIVOT_X} y="224" text-anchor="middle" fill="var(--w-text-body)" font-size="8.2">
				Координата q = {((cur.phi * 180) / Math.PI).toFixed(0)}° · Импульс p = {cur.p.toFixed(2)}
			</text>
			<text x={PIVOT_X} y="238" text-anchor="middle" fill="var(--w-accent)" font-size="7.8" font-weight="700">
				Гамильтониан H = T + U = {cur.H.toFixed(2)} (const)
			</text>

			<!-- ПРАВАЯ ЧАСТЬ: ФАЗОВАЯ ПЛОСКОСТЬ (q, p) -->
			<rect
				x={PHASE_X}
				y={PHASE_Y}
				width={PHASE_W}
				height={PHASE_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<!-- Оси фазовой плоскости -->
			<line
				x1={PHASE_X}
				y1={CENTER_Y}
				x2={PHASE_X + PHASE_W}
				y2={CENTER_Y}
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>
			<line
				x1={CENTER_X}
				y1={PHASE_Y}
				x2={CENTER_X}
				y2={PHASE_Y + PHASE_H}
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<!-- Подписи осей -->
			<text
				x={PHASE_X + PHASE_W - 6}
				y={CENTER_Y - 5}
				text-anchor="end"
				fill="var(--w-text-muted)"
				font-size="8"
			>
				+q (угол)
			</text>
			<text
				x={PHASE_X + 6}
				y={CENTER_Y - 5}
				text-anchor="start"
				fill="var(--w-text-dim)"
				font-size="7.5"
			>
				−q
			</text>
			<text
				x={CENTER_X + 6}
				y={PHASE_Y + 11}
				text-anchor="start"
				fill="#38bdf8"
				font-size="8"
			>
				+p (импульс)
			</text>
			<text
				x={CENTER_X + 6}
				y={PHASE_Y + PHASE_H - 5}
				text-anchor="start"
				fill="var(--w-text-dim)"
				font-size="7.5"
			>
				−p
			</text>

			<!-- Фоновые изолинии энергии H = const -->
			{#each isoContours as iso}
				<path
					d={iso.d}
					fill="none"
					stroke="var(--w-border-subtle)"
					stroke-width="1"
					stroke-dasharray="2,3"
				/>
			{/each}

			<!-- Векторное поле потока Гамильтона -->
			{#if showFlow}
				{#each flowVectors as fv}
					<line
						x1={fv.x1}
						y1={fv.y1}
						x2={fv.x2}
						y2={fv.y2}
						stroke="var(--w-text-dim)"
						stroke-width="0.9"
						opacity="0.55"
						marker-end="url(#hamFlowArrow)"
					/>
				{/each}
			{/if}

			<!-- Активная орбита текущего гамильтониана H -->
			<path
				d={activeLoopPath}
				fill="none"
				stroke="var(--w-accent)"
				stroke-width="2.2"
				opacity="0.85"
			/>

			<!-- Капля Лиувилля (облако 8 соседних состояний с постоянной площадью) -->
			{#if showLiouville}
				<polygon
					points={liouvillePatch.polygon}
					fill="#38bdf8"
					fill-opacity="0.22"
					stroke="#38bdf8"
					stroke-width="1.3"
				/>
				{#each liouvillePatch.points as lp}
					<circle cx={lp.x} cy={lp.y} r="2" fill="#38bdf8" />
				{/each}
			{/if}

			<!-- Проекции текущей точки на оси q и p -->
			<line
				x1={statePx}
				y1={statePy}
				x2={statePx}
				y2={CENTER_Y}
				stroke="#a855f7"
				stroke-width="1"
				stroke-dasharray="2,2"
				opacity="0.75"
			/>
			<line
				x1={statePx}
				y1={statePy}
				x2={CENTER_X}
				y2={statePy}
				stroke="#38bdf8"
				stroke-width="1"
				stroke-dasharray="2,2"
				opacity="0.75"
			/>

			<!-- Вектор движения точки вдоль изолинии H -->
			{#if phaseTangent.visible}
				<line
					x1={statePx}
					y1={statePy}
					x2={phaseTangent.x2}
					y2={phaseTangent.y2}
					stroke="var(--w-accent)"
					stroke-width="1.8"
					marker-end="url(#hamStateArrow)"
				/>
			{/if}

			<!-- Изображающая точка состояния системы (q, p) -->
			<circle
				cx={statePx}
				cy={statePy}
				r="5.2"
				fill="var(--w-accent)"
				stroke="var(--w-bg-stage)"
				stroke-width="1.5"
			/>

			<!-- Легенда под фазовым портретом -->
			<line x1={PHASE_X} y1="236" x2={PHASE_X + 16} y2="236" stroke="var(--w-accent)" stroke-width="2.2" />
			<text x={PHASE_X + 20} y="239" fill="var(--w-accent)" font-size="7.6" font-weight="700">
				Орбита H = {cur.H.toFixed(2)}
			</text>

			<line x1={PHASE_X + 104} y1="236" x2={PHASE_X + 120} y2="236" stroke="var(--w-border-subtle)" stroke-width="1.2" stroke-dasharray="2,2" />
			<text x={PHASE_X + 124} y="239" fill="var(--w-text-muted)" font-size="7.6">
				Другие уровни H
			</text>

			{#if showLiouville}
				<rect x={PHASE_X + 216} y="232" width="10" height="7" fill="#38bdf8" fill-opacity="0.3" stroke="#38bdf8" stroke-width="1" />
				<text x={PHASE_X + 230} y="239" fill="#38bdf8" font-size="7.6">
					Объём Лиувилля
				</text>
			{/if}
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			{#if showLiouville}
				<b>Теорема Лиувилля в действии:</b> голубое облако соседних состояний вытягивается и поворачивается вдоль энергетического желоба, но его <b>фазовая площадь остаётся неизменной</b> (несжимаемая жидкость).
			{:else if Math.abs(cur.phi) < 0.06}
				<b>Нижняя точка (q ≈ 0):</b> вся полная энергия H перешла в импульс p — точка пересекает вертикальную ось в самой высокой или самой низкой точке орбиты.
			{:else if Math.abs(cur.p) < 0.12}
				<b>Точка разворота (p ≈ 0):</b> импульс обнулился, вся энергия H запасена в высоте U(q) — точка коснулась горизонтальной оси и меняет знак импульса.
			{:else}
				<b>Взгляд Гамильтона:</b> состояние системы (янтарная точка) скользит по замкнутой линии постоянной энергии <b>H = T + U = {cur.H.toFixed(2)}</b>, переливая энергию между координатой q и импульсом p.
			{/if}
		</div>
	</div>
</div>

