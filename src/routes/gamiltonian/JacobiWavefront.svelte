<script>
	import '#lib/styles/widget.scss';

	// Геометрия общего SVG-холста
	const W = 580;
	const H = 256;

	// Область визуализации волнового фронта и траекторий
	const SCENE_X = 24;
	const SCENE_Y = 26;
	const SCENE_W = 532;
	const SCENE_H = 196;

	// Режимы задачи: 'plane' (плоский фронт), 'point' (точечный источник), 'lens' (потенциальная линза)
	let mode = $state('lens');
	let playing = $state(true);
	let time = $state(1.8);
	let showFronts = $state(true);
	let showRays = $state(true);
	let showNormals = $state(true);

	const MODES = Array(
		{ id: 'plane', label: 'Плоский фронт (свободное движение)' },
		{ id: 'point', label: 'Точечный источник (веер лучей)' },
		{ id: 'lens', label: 'Потенциальная горка (преломление)' }
	);

	// Параметры потенциальной горки в центре сцены (для режима 'lens')
	const LENS_CX = SCENE_X + SCENE_W * 0.48;
	const LENS_CY = SCENE_Y + SCENE_H * 0.5;
	const LENS_R = 64;

	// Точечный источник слева (для режима 'point')
	const SRC_X = SCENE_X + 42;
	const SRC_Y = SCENE_Y + SCENE_H * 0.5;

	// Анимация бегущего действия S
	$effect(() => {
		if (!playing) return;
		const timer = setInterval(() => {
			time += 0.04;
			if (time > 12) {
				time -= 12;
			}
		}, 30);
		return () => clearInterval(timer);
	});

	// Вычисление скалярного поля действия S(x, y) (эйконала) в каждой точке сцены
	function calcActionField(x, y, currentMode) {
		if (currentMode === 'plane') {
			return (x - SCENE_X) * 0.045;
		}
		if (currentMode === 'point') {
			const dx = x - SRC_X;
			const dy = y - SRC_Y;
			return Math.sqrt(dx * dx + dy * dy) * 0.048;
		}
		// Режим 'lens': плоская волна набегает на потенциальную горку U(x, y),
		// где импульс p = sqrt(2m(E - U)) меньше, а шаг фазы действия dS = p dx меняется
		const baseS = (x - SCENE_X) * 0.045;
		const dx = x - LENS_CX;
		const dy = y - LENS_CY;
		const r2 = dx * dx + dy * dy;
		// Локальная задержка волнового фронта в области высокого потенциала
		const delay = 1.45 * Math.exp(-r2 / (LENS_R * LENS_R * 0.85));
		// Волновой фронт отстаёт в центре горки (S меньше при том же x, значит изо-линия выгибается вперёд/назад)
		return baseS - delay;
	}

	// Градиент действия grad(S) = (∂S/∂x, ∂S/∂y) — он задаёт вектор импульса p частицы
	function calcGradS(x, y, currentMode) {
		const eps = 1.5;
		const dSdx = (calcActionField(x + eps, y, currentMode) - calcActionField(x - eps, y, currentMode)) / (2 * eps);
		const dSdy = (calcActionField(x, y + eps, currentMode) - calcActionField(x, y - eps, currentMode)) / (2 * eps);
		return { px: dSdx, py: dSdy };
	}

	// Трассировка траекторий частиц строго по нормали к поверхностям S = const (dx/ds = p / |p|)
	const rayPaths = $derived.by(() => {
		const paths = Array();
		const normals = Array();

		if (mode === 'plane') {
			const count = 7;
			for (let i = 0; i < count; i += 1) {
				const y = SCENE_Y + 20 + (i / (count - 1)) * (SCENE_H - 40);
				paths.push(`M ${SCENE_X + 8},${y.toFixed(1)} L ${SCENE_X + SCENE_W - 8},${y.toFixed(1)}`);
				// Отметки прямого угла на бегущем фронте
				const frontX = SCENE_X + (((time * 26) % (SCENE_W - 30)) + 15);
				if (frontX > SCENE_X + 12 && frontX < SCENE_X + SCENE_W - 12) {
					normals.push({ x: frontX, y, angleDeg: 0 });
				}
			}
			return { paths, normals };
		}

		if (mode === 'point') {
			const count = 9;
			const maxR = SCENE_W - 58;
			const curR = ((time * 28) % (maxR - 20)) + 20;
			for (let i = 0; i < count; i += 1) {
				const ang = -0.58 + (i / (count - 1)) * 1.16;
				const ex = SRC_X + Math.cos(ang) * maxR;
				const ey = SRC_Y + Math.sin(ang) * maxR;
				paths.push(`M ${SRC_X.toFixed(1)},${SRC_Y.toFixed(1)} L ${ex.toFixed(1)},${ey.toFixed(1)}`);

				const nx = SRC_X + Math.cos(ang) * curR;
				const ny = SRC_Y + Math.sin(ang) * curR;
				if (nx < SCENE_X + SCENE_W - 10 && ny > SCENE_Y + 8 && ny < SCENE_Y + SCENE_H - 8) {
					normals.push({ x: nx, y: ny, angleDeg: (ang * 180) / Math.PI });
				}
			}
			return { paths, normals };
		}

		// Режим 'lens': численное интегрирование лучей вдоль grad(S) (ортогонально волновым фронтам)
		const count = 9;
		for (let i = 0; i < count; i += 1) {
			let rx = SCENE_X + 10;
			let ry = SCENE_Y + 18 + (i / (count - 1)) * (SCENE_H - 36);
			const pts = Array(`M ${rx.toFixed(1)},${ry.toFixed(1)}`);
			const stepLen = 4.5;
			const maxSteps = 130;

			// Целевое значение S активного бегущего фронта для отметки перпендикуляра
			const targetS = (time * 1.15) % 22;
			let bestNorm = null;
			let bestDiff = 999;

			for (let s = 0; s < maxSteps; s += 1) {
				const g = calcGradS(rx, ry, 'lens');
				const mag = Math.sqrt(g.px * g.px + g.py * g.py);
				if (mag < 1e-5) break;
				const vx = g.px / mag;
				const vy = g.py / mag;
				rx += vx * stepLen;
				ry += vy * stepLen;

				if (rx > SCENE_X + SCENE_W - 8 || ry < SCENE_Y + 6 || ry > SCENE_Y + SCENE_H - 6) {
					break;
				}
				pts.push(`L ${rx.toFixed(1)},${ry.toFixed(1)}`);

				const sHere = calcActionField(rx, ry, 'lens');
				const diff = Math.abs(((sHere - targetS + 11) % 22) - 11);
				if (diff < bestDiff && rx > SCENE_X + 24 && rx < SCENE_X + SCENE_W - 24) {
					bestDiff = diff;
					bestNorm = {
						x: rx,
						y: ry,
						angleDeg: (Math.atan2(vy, vx) * 180) / Math.PI
					};
				}
			}
			paths.push(pts.join(' '));
			if (bestNorm && bestDiff < 0.25) {
				normals.push(bestNorm);
			}
		}

		return { paths, normals };
	});

	// Построение линий постоянного действия S(x, y) = const (волновых фронтов Якоби)
	const waveFrontPaths = $derived.by(() => {
		const fronts = Array();
		const spacing = 1.65;
		const phaseShift = (time * 1.15) % spacing;

		if (mode === 'plane') {
			const pxStep = spacing / 0.045;
			for (let x = SCENE_X + (phaseShift / 0.045); x < SCENE_X + SCENE_W - 6; x += pxStep) {
				fronts.push({
					d: `M ${x.toFixed(1)},${SCENE_Y + 6} L ${x.toFixed(1)},${SCENE_Y + SCENE_H - 6}`,
					isPrimary: false
				});
			}
			if (fronts.length > 2) {
				fronts[Math.floor(fronts.length / 2)].isPrimary = true;
			}
			return fronts;
		}

		if (mode === 'point') {
			const rStep = spacing / 0.048;
			const maxR = SCENE_W - 46;
			for (let r = (phaseShift / 0.048) + 12; r < maxR; r += rStep) {
				// Дуга окружности в пределах сцены
				const halfAng = 0.68;
				const x1 = SRC_X + Math.cos(-halfAng) * r;
				const y1 = Math.max(SCENE_Y + 6, SRC_Y + Math.sin(-halfAng) * r);
				const x2 = SRC_X + Math.cos(halfAng) * r;
				const y2 = Math.min(SCENE_Y + SCENE_H - 6, SRC_Y + Math.sin(halfAng) * r);
				fronts.push({
					d: `M ${x1.toFixed(1)},${y1.toFixed(1)} A ${r.toFixed(1)} ${r.toFixed(1)} 0 0 1 ${x2.toFixed(1)},${y2.toFixed(1)}`,
					isPrimary: false
				});
			}
			if (fronts.length > 2) {
				fronts[Math.floor(fronts.length / 2)].isPrimary = true;
			}
			return fronts;
		}

		// Режим 'lens': для каждого уровня S_k находим x(y) методом бисекции, так как S монотонно растёт по x
		const sMax = calcActionField(SCENE_X + SCENE_W - 8, SCENE_Y + 10, 'lens');
		const ySamples = 46;

		for (let sTarget = phaseShift + 0.4; sTarget < sMax; sTarget += spacing) {
			const pts = Array();
			for (let iy = 0; iy <= ySamples; iy += 1) {
				const y = SCENE_Y + 6 + (iy / ySamples) * (SCENE_H - 12);
				let lo = SCENE_X + 4;
				let hi = SCENE_X + SCENE_W - 4;
				if (calcActionField(lo, y, 'lens') > sTarget || calcActionField(hi, y, 'lens') < sTarget) {
					continue;
				}
				for (let iter = 0; iter < 14; iter += 1) {
					const mid = 0.5 * (lo + hi);
					if (calcActionField(mid, y, 'lens') < sTarget) {
						lo = mid;
					} else {
						hi = mid;
					}
				}
				const xFound = 0.5 * (lo + hi);
				pts.push(`${pts.length === 0 ? 'M' : 'L'}${xFound.toFixed(1)},${y.toFixed(1)}`);
			}
			if (pts.length > 4) {
				fronts.push({
					d: pts.join(' '),
					isPrimary: false
				});
			}
		}

		if (fronts.length > 2) {
			fronts[Math.floor(fronts.length / 2)].isPrimary = true;
		}
		return fronts;
	});

	function selectMode(id) {
		mode = id;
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
		</div>

		<div class="z-widget-group">
			<span class="z-widget-label">Картина:</span>
			{#each MODES as m}
				<button
					type="button"
					class="z-widget-btn"
					class:active={mode === m.id}
					onclick={() => selectMode(m.id)}
				>
					{m.label}
				</button>
			{/each}
		</div>

		<div class="z-widget-group">
			<label class="z-widget-check">
				<input type="checkbox" bind:checked={showFronts} />
				<span>Волны действия S</span>
			</label>
			<label class="z-widget-check cold">
				<input type="checkbox" bind:checked={showRays} />
				<span>Траектории (p = ∇S)</span>
			</label>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="0 0 {W} {H}"
			aria-label="Уравнение Гамильтона — Якоби: поверхности постоянного действия S и ортогональные траектории частиц"
		>
			<defs>
				<radialGradient id="jacobiLensGrad" cx="50%" cy="50%" r="50%">
					<stop offset="0%" stop-color="#a855f7" stop-opacity="0.34" />
					<stop offset="65%" stop-color="#a855f7" stop-opacity="0.12" />
					<stop offset="100%" stop-color="#a855f7" stop-opacity="0" />
				</radialGradient>
				<marker
					id="jacobiRayArrow"
					markerWidth="6"
					markerHeight="6"
					refX="5"
					refY="3"
					orient="auto"
				>
					<path d="M0,0 L6,3 L0,6 Z" fill="#38bdf8" />
				</marker>
			</defs>

			<!-- Заголовок сцены -->
			<text
				x={W / 2}
				y="15"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9"
				font-weight="700"
			>
				Оптико-механическая аналогия Якоби: волны действия S = const и лучи-траектории
			</text>

			<!-- Рамка пространства -->
			<rect
				x={SCENE_X}
				y={SCENE_Y}
				width={SCENE_W}
				height={SCENE_H}
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border-control)"
				stroke-width="1"
			/>

			<!-- Потенциальная горка / линза (только в режиме 'lens') -->
			{#if mode === 'lens'}
				<circle
					cx={LENS_CX}
					cy={LENS_CY}
					r={LENS_R * 1.35}
					fill="url(#jacobiLensGrad)"
				/>
				<circle
					cx={LENS_CX}
					cy={LENS_CY}
					r={LENS_R * 0.72}
					fill="none"
					stroke="#a855f7"
					stroke-width="1"
					stroke-dasharray="3,3"
					opacity="0.7"
				/>
				<text
					x={LENS_CX}
					y={LENS_CY + 3}
					text-anchor="middle"
					fill="#a855f7"
					font-size="8"
					font-weight="700"
				>
					Потенциал U(x, y)
				</text>
			{/if}

			<!-- Точечный источник (только в режиме 'point') -->
			{#if mode === 'point'}
				<circle
					cx={SRC_X}
					cy={SRC_Y}
					r="5"
					fill="var(--w-accent)"
					stroke="var(--w-bg-stage)"
					stroke-width="1.5"
				/>
				<text
					x={SRC_X}
					y={SRC_Y - 10}
					text-anchor="middle"
					fill="var(--w-accent)"
					font-size="7.8"
					font-weight="700"
				>
					Источник S₀
				</text>
			{/if}

			<!-- Поверхности постоянного действия S = const (волновые фронты Якоби) -->
			{#if showFronts}
				{#each waveFrontPaths as wf}
					<path
						d={wf.d}
						fill="none"
						stroke="var(--w-accent)"
						stroke-width={wf.isPrimary ? '2.5' : '1.4'}
						opacity={wf.isPrimary ? '0.95' : '0.45'}
					/>
				{/each}
			{/if}

			<!-- Траектории частиц (ортогональные лучи p = ∇S) -->
			{#if showRays}
				{#each rayPaths.paths as rp}
					<path
						d={rp}
						fill="none"
						stroke="#38bdf8"
						stroke-width="1.5"
						opacity="0.85"
						marker-end="url(#jacobiRayArrow)"
					/>
				{/each}
			{/if}

			<!-- Значки прямого угла 90° между волновым фронтом и траекторией -->
			{#if showFronts && showRays && showNormals}
				{#each rayPaths.normals as nm}
					<g transform="translate({nm.x.toFixed(1)}, {nm.y.toFixed(1)}) rotate({nm.angleDeg.toFixed(1)})">
						<path
							d="M 0,-6 L 6,-6 L 6,0"
							fill="none"
							stroke="var(--w-text-main)"
							stroke-width="1"
							opacity="0.85"
						/>
						<circle cx="0" cy="0" r="2.2" fill="var(--w-text-main)" />
					</g>
				{/each}
			{/if}

			<!-- Подписи направления движения -->
			<text
				x={SCENE_X + 10}
				y={SCENE_Y + SCENE_H - 8}
				fill="var(--w-text-dim)"
				font-size="7.5"
			>
				Старт (t = 0)
			</text>
			<text
				x={SCENE_X + SCENE_W - 10}
				y={SCENE_Y + SCENE_H - 8}
				text-anchor="end"
				fill="var(--w-text-dim)"
				font-size="7.5"
			>
				Направление эволюции действия S →
			</text>

			<!-- Легенда внизу -->
			<line x1={SCENE_X} y1="238" x2={SCENE_X + 18} y2="238" stroke="var(--w-accent)" stroke-width="2.4" />
			<text x={SCENE_X + 22} y="241" fill="var(--w-accent)" font-size="7.7" font-weight="700">
				Гребни действия S(q, t) = const (взгляд Якоби)
			</text>

			<line x1={SCENE_X + 236} y1="238" x2={SCENE_X + 254} y2="238" stroke="#38bdf8" stroke-width="1.8" />
			<text x={SCENE_X + 258} y="241" fill="#38bdf8" font-size="7.7">
				Траектории частиц p = ∂S/∂q (взгляд Лагранжа)
			</text>

			<path d="M {SCENE_X + 462},235 L {SCENE_X + 468},235 L {SCENE_X + 468},241" fill="none" stroke="var(--w-text-main)" stroke-width="1.1" />
			<text x={SCENE_X + 473} y="241" fill="var(--w-text-main)" font-size="7.7">
				Угол 90°
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			{#if mode === 'lens'}
				<b>Потенциальная горка (аналог линзы):</b> в области высокого потенциала U импульс частицы падает, волновой фронт действия S выгибается — и траектории частиц плавно огибают препятствие, сохраняя <b>строго прямой угол 90°</b> с гребнем волны.
			{:else if mode === 'point'}
				<b>Точечный источник:</b> действие S расходится концентрическими кругами, словно круги по воде от брошенного камня, а траектории частиц разлетаются радиальными лучами перпендикулярно фронтам.
			{:else}
				<b>Свободное движение:</b> волновые гребни действия S = const идут ровными шеренгами, а траектории частиц пронзают их по прямой под углом 90°.
			{/if}
		</div>
	</div>
</div>
