<script>
	import { onMount } from 'svelte';
	import '#lib/styles/widget.scss';

	// Геометрия установки (в см, масштаб 1 см = 7 px)
	const C_CM = 15; // половина расстояния между отверстиями (30 / 2)
	const A_CM = 25; // большая полуось (сумма нитей 50 / 2)
	const B_CM = 20; // малая полуось sqrt(25^2 - 15^2)
	const SCALE = 7;

	const cx = C_CM * SCALE; // 105 px
	const rx = A_CM * SCALE; // 175 px
	const ry = B_CM * SCALE; // 140 px

	// Ощутимый радиус корпуса карандаша
	const PENCIL_R = 9;

	// Старт в верхней точке эллипса (-90° в экранных координатах SVG)
	const START_ANGLE = -Math.PI / 2;

	let targetSweepDeg = $state(0);
	let currentSweepDeg = $state(0);
	let isPlaying = $state(false);
	let animId = null;

	// Вычисление касательных от фокусов к окружности тела карандаша (вид сверху)
	let geo = $derived.by(() => {
		const sweepRad = (currentSweepDeg * Math.PI) / 180;
		const angle = START_ANGLE - sweepRad;

		const px = rx * Math.cos(angle);
		const py = ry * Math.sin(angle);

		const f1x = -cx;
		const f1y = 0;
		const f2x = cx;
		const f2y = 0;

		function getTangent(fx, fy, side) {
			const dx = fx - px;
			const dy = fy - py;
			const d = Math.hypot(dx, dy);
			const r = Math.min(PENCIL_R, d * 0.85);
			const baseAngle = Math.atan2(dy, dx);
			const offset = Math.acos(r / d);
			const tAngle = baseAngle + side * offset;
			return {
				tx: px + r * Math.cos(tAngle),
				ty: py + r * Math.sin(tAngle),
				tAngle
			};
		}

		// Синяя нить огибает карандаш СЛЕВА (side = +1)
		const blueTan = getTangent(f1x, f1y, 1);
		// Красная нить огибает карандаш СПРАВА (side = -1)
		const redTan = getTangent(f2x, f2y, -1);

		// Проверка реального геометрического пересечения отрезков (F1 -> blueTan) и (F2 -> redTan)
		let crossPoint = null;
		const x1 = f1x, y1 = f1y, x2 = blueTan.tx, y2 = blueTan.ty;
		const x3 = f2x, y3 = f2y, x4 = redTan.tx, y4 = redTan.ty;
		const denom = (x1 - x2) * (y3 - y4) - (y1 - y2) * (x3 - x4);

		if (Math.abs(denom) > 0.001) {
			const t = ((x1 - x3) * (y3 - y4) - (y1 - y3) * (x3 - x4)) / denom;
			const u = -((x1 - x2) * (y1 - y3) - (y1 - y2) * (x1 - x3)) / denom;
			if (t >= 0 && t <= 1 && u >= 0 && u <= 1) {
				crossPoint = {
					x: x1 + t * (x2 - x1),
					y: y1 + t * (y2 - y1)
				};
			}
		}

		const isCrossed = crossPoint !== null;

		return {
			px,
			py,
			f1x,
			f1y,
			f2x,
			f2y,
			blueTan,
			redTan,
			isCrossed,
			crossPoint
		};
	});

	// Прочерченная дуга эллипса
	let drawnArc = $derived.by(() => {
		if (currentSweepDeg <= 0.1) return '';
		const sweepRad = (currentSweepDeg * Math.PI) / 180;
		const steps = Math.max(2, Math.ceil(currentSweepDeg / 2));
		let d = '';
		for (let i = 0; i <= steps; i++) {
			const a = START_ANGLE - (sweepRad * i) / steps;
			const x = (rx * Math.cos(a)).toFixed(2);
			const y = (ry * Math.sin(a)).toFixed(2);
			d += i === 0 ? `M ${x} ${y}` : ` L ${x} ${y}`;
		}
		return d;
	});

	function runScenario(deg) {
		// Если уже ушли дальше целевого угла (например, после 110° нажали 90°) — перезапускаем с нуля
		if (currentSweepDeg >= deg - 0.1) {
			currentSweepDeg = 0;
		}
		targetSweepDeg = deg;
		isPlaying = true;
	}

	function resetWidget() {
		isPlaying = false;
		targetSweepDeg = 0;
		currentSweepDeg = 0;
	}

	$effect(() => {
		if (!isPlaying) return;
		let last = performance.now();

		function loop(now) {
			if (!isPlaying) return;
			const dt = Math.min((now - last) / 1000, 0.05);
			last = now;

			currentSweepDeg += dt * 42;
			if (currentSweepDeg >= targetSweepDeg) {
				currentSweepDeg = targetSweepDeg;
				isPlaying = false;
				return;
			}
			animId = requestAnimationFrame(loop);
		}

		animId = requestAnimationFrame(loop);
		return () => {
			if (animId) cancelAnimationFrame(animId);
		};
	});

	onMount(() => {
		resetWidget();
	});
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Сценарий:</span>
			<button
				class="z-widget-btn"
				class:active={targetSweepDeg === 90}
				onclick={() => runScenario(90)}
			>
				Дуга 90 градусов
			</button>
			<button
				class="z-widget-btn"
				class:active={targetSweepDeg === 110}
				onclick={() => runScenario(110)}
			>
				Дуга 110 градусов
			</button>
		</div>

		<div class="z-widget-group" style="font-family: var(--w-font-mono); font-size: 0.78rem;">
			<span>Пройдено: <strong>{Math.round(currentSweepDeg)}°</strong></span>
			{#if geo.isCrossed}
				<span style="color: var(--w-accent-err); font-weight: 700; margin-left: 0.5rem;">
					● НАХЛЁСТ НИТЕЙ
				</span>
			{/if}
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="-230 -165 460 275"
			ondblclick={resetWidget}
			role="img"
			aria-label="Вид сверху: рисование эллипса с помощью линейки на липучке и карандаша"
		>
			<!-- Поверхность стола / фанеры -->
			<rect
				x="-215"
				y="-155"
				width="430"
				height="255"
				rx="6"
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border)"
				stroke-width="1"
			/>

			<!-- Оси -->
			<line x1="-200" y1="0" x2="200" y2="0" stroke="var(--w-border-control)" stroke-dasharray="4 4" />
			<line x1="0" y1="-148" x2="0" y2="85" stroke="var(--w-border-control)" stroke-dasharray="4 4" />

			<!-- Пунктирный контур эллипса -->
			<ellipse
				cx="0"
				cy="0"
				rx={rx}
				ry={ry}
				fill="none"
				stroke="var(--w-border-control)"
				stroke-width="1.2"
				stroke-dasharray="3 4"
				opacity="0.6"
			/>

			<!-- Прочерченная карандашом дуга -->
			{#if drawnArc}
				<path
					d={drawnArc}
					fill="none"
					stroke="var(--w-text-main)"
					stroke-width="2.5"
					stroke-linecap="round"
				/>
			{/if}

			<!-- Линейка-планка внизу (основание треугольника, вид сверху) -->
			<g transform="translate(0, 0)">
				<!-- Подложка липучки (чуть выступает по краям) -->
				<rect
					x={-cx - 24}
					y="-11"
					width={(cx + 24) * 2}
					height="22"
					rx="3"
					fill="rgba(255, 255, 255, 0.04)"
					stroke="var(--w-border-control)"
					stroke-dasharray="2 2"
				/>
				<!-- Сама деревянная/пластиковая линейка 30 см -->
				<rect
					x={-cx - 20}
					y="-9"
					width={(cx + 20) * 2}
					height="18"
					rx="2"
					fill="#292520"
					stroke="#78716c"
					stroke-width="1.2"
				/>
				<!-- Деления на линейке -->
				{#each Array.from({ length: 25 }, (_, i) => -120 + i * 10) as tickX}
					<line
						x1={tickX}
						y1="9"
						x2={tickX}
						y2={tickX % 50 === 0 ? 3 : 5.5}
						stroke="#a8a29e"
						stroke-width="0.9"
					/>
				{/each}
				<text x="0" y="21" text-anchor="middle" fill="var(--w-text-muted)" font-size="10">
					Съёмная планка 30 см на липучке
				</text>
			</g>

			<!-- Скруглённый обхват нити вокруг круглого тела карандаша -->
			<circle
				cx={geo.px}
				cy={geo.py}
				r={PENCIL_R + 1}
				fill="none"
				stroke="url(#threadGrad)"
				stroke-width="2.4"
				opacity="0.9"
			/>
			<defs>
				<linearGradient id="threadGrad" x1="0%" y1="0%" x2="100%" y2="0%">
					<stop offset="0%" stop-color="var(--w-accent-cold)" />
					<stop offset="50%" stop-color="#a855f7" />
					<stop offset="100%" stop-color="var(--w-accent-err)" />
				</linearGradient>
			</defs>

			<!-- СИНЕЕ ПЛЕЧО НИТИ (левое, к узелку F1) — рисуется первым (лежит снизу при нахлёсте) -->
			<line
				x1={geo.f1x}
				y1={geo.f1y}
				x2={geo.blueTan.tx}
				y2={geo.blueTan.ty}
				stroke="var(--w-accent-cold)"
				stroke-width="2.6"
				stroke-linecap="round"
			/>

			<!-- КРАСНОЕ ПЛЕЧО НИТИ (правое, к узелку F2) — рисуется вторым (нахлёстывается ПОВЕРХ синей) -->
			<line
				x1={geo.f2x}
				y1={geo.f2y}
				x2={geo.redTan.tx}
				y2={geo.redTan.ty}
				stroke="var(--w-accent-err)"
				stroke-width="2.6"
				stroke-linecap="round"
			/>

			<!-- Узелки в отверстиях планки -->
			<g transform={`translate(${geo.f1x}, ${geo.f1y})`}>
				<circle r="4.5" fill="var(--w-bg-card)" stroke="var(--w-accent-cold)" stroke-width="2" />
				<circle r="1.8" fill="var(--w-accent-cold)" />
				<text x="-10" y="-13" text-anchor="end" fill="var(--w-accent-cold)" font-size="10.5" font-weight="700">
					Левый узелок
				</text>
			</g>

			<g transform={`translate(${geo.f2x}, ${geo.f2y})`}>
				<circle r="4.5" fill="var(--w-bg-card)" stroke="var(--w-accent-err)" stroke-width="2" />
				<circle r="1.8" fill="var(--w-accent-err)" />
				<text x="10" y="-13" text-anchor="start" fill="var(--w-accent-err)" font-size="10.5" font-weight="700">
					Правый узелок
				</text>
			</g>

			<!-- Подсветка точки нахлёста при дуге > 95° -->
			{#if geo.crossPoint}
				<g transform={`translate(${geo.crossPoint.x}, ${geo.crossPoint.y})`}>
					<circle r="8" fill="none" stroke="var(--w-accent-err)" stroke-width="1.5" stroke-dasharray="2 2" />
					<text x="-12" y="4" text-anchor="end" fill="var(--w-accent-err)" font-size="10.5" font-weight="700">
						Нахлёст!
					</text>
				</g>
			{/if}

			<!-- Тело карандаша (вид сверху — круг диаметром ~0.5 см с грифелем в центре) -->
			<g transform={`translate(${geo.px}, ${geo.py})`}>
				<!-- Внешний ободок корпуса -->
				<circle r={PENCIL_R} fill="#f59e0b" stroke="#b45309" stroke-width="1.5" />
				<!-- Деревянный срез конуса -->
				<circle r={PENCIL_R * 0.62} fill="#e2d8c3" />
				<!-- Графитовый стержень в центре -->
				<circle r={PENCIL_R * 0.25} fill="#181613" />
			</g>

			<!-- Стрелка направления движения (против часовой стрелки) -->
			<text x="-135" y="-128" fill="var(--w-text-muted)" font-size="10.5">
				↺ Против часовой стрелки
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if geo.isCrossed}
				<b style="color: var(--w-accent-err);">Перехлёст после 90°!</b>
				Миновав левый узелок, карандаш опускается ниже планки, и правая (красная) нить ложится поверх левой (синей).
			{:else}
				<b>Первая четверть (до 90°):</b>
				нить плавно огибает круглый корпус карандаша, но красная и синяя ветви пока не пересекаются. Попробуйте «Дугу 110 градусов».
			{/if}
		</span>
	</div>
</div>
