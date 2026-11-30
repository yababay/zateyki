<script>
	import { onMount } from 'svelte';
	import '#lib/styles/widget.scss';

	// Базовая геометрия (1 см = 7 px)
	const SCALE = 7;
	const F1_X_CM = -15; // левый гвоздик неподвижен (-15 см = -105 px)
	const F2_START_CM = 15; // правый гвоздик стартует на +15 см (+105 px)
	const F2_MIN_CM = -13.4; // минимальное сближение (остаётся зазор ~1.6 см на шляпки гвоздиков)

	// Шкала эволюции: t от 0 до 8.5 витков
	// 0 .. 5.0 витков: сближение гвоздиков, уменьшение эксцентриситета e -> 0 (почти круг)
	// 5.0 .. 8.5 витков: гвоздики сошлись, нить наматывается на шляпки, спиральное падение карандаша
	const MAX_TURNS = 8.5;
	const CONVERGE_TURNS = 5.0;

	let turns = $state(0);
	let phaseAngle = $state(-Math.PI / 2);
	let isPlaying = $state(false);
	let animId = null;

	// Вычисление мгновенных параметров орбиты по числу оборотов t
	function getOrbitState(tVal, angleVal) {
		const t = Math.max(0, Math.min(MAX_TURNS, tVal));

		// Прогресс сближения гвоздиков (0 .. 1)
		const conv = Math.min(1, t / CONVERGE_TURNS);
		// Прогресс спирального падения после сближения (0 .. 1)
		const spiral = t <= CONVERGE_TURNS ? 0 : (t - CONVERGE_TURNS) / (MAX_TURNS - CONVERGE_TURNS);

		// Координаты гвоздиков (в см)
		const f1Cm = F1_X_CM;
		const f2Cm = F2_START_CM + (F2_MIN_CM - F2_START_CM) * conv;

		// Центр эллипса смещается влево вслед за серединой между гвоздиками
		const centerCm = (f1Cm + f2Cm) / 2;
		const cCm = (f2Cm - f1Cm) / 2; // половина расстояния между гвоздиками

		// Большая полуось a плавно уменьшается за счёт скручивания нити (с 25 см до 13.5 см на этапе сближения),
		// а на этапе спирали стремительно падает до 1.2 см (падение на шляпки гвоздиков)
		const aBeforeSpiral = 25 - 11.5 * conv;
		const aCm = aBeforeSpiral * (1 - 0.91 * Math.pow(spiral, 1.15));
		const bCm = Math.sqrt(Math.max(0.5, aCm * aCm - cCm * cCm));

		// Эксцентриситет e = c / a
		const ecc = aCm > 0.1 ? Math.min(0.99, cCm / aCm) : 0;

		// Положение карандаша (в px)
		const px = (centerCm + aCm * Math.cos(angleVal)) * SCALE;
		const py = bCm * Math.sin(angleVal) * SCALE;

		// Запас хода до катастрофы (в % по шкале планки)
		const lifeLeftPct = Math.max(0, Math.round((1 - conv) * 100));

		return {
			t,
			conv,
			spiral,
			f1Px: f1Cm * SCALE,
			f2Px: f2Cm * SCALE,
			centerPx: centerCm * SCALE,
			aCm,
			bCm,
			ecc,
			px,
			py,
			lifeLeftPct,
			isCatastrophe: spiral > 0.02,
			isFinished: t >= MAX_TURNS - 0.01
		};
	}

	let current = $derived.by(() => getOrbitState(turns, phaseAngle));

	// Формирование непрерывного следа пройденной траектории (показываем последние ~2.5 витка или всю спираль)
	let trailPath = $derived.by(() => {
		if (turns <= 0.02) return '';
		const spanTurns = current.isCatastrophe ? Math.min(turns, 4.2) : Math.min(turns, 1.35);
		const tStart = turns - spanTurns;
		const steps = Math.max(24, Math.ceil(spanTurns * 65));

		let d = '';
		for (let i = 0; i <= steps; i++) {
			const frac = i / steps;
			const ti = tStart + spanTurns * frac;
			const ai = phaseAngle - (turns - ti) * Math.PI * 2;
			const st = getOrbitState(ti, ai);
			d += i === 0 ? `M ${st.px.toFixed(1)} ${st.py.toFixed(1)}` : ` L ${st.px.toFixed(1)} ${st.py.toFixed(1)}`;
		}
		return d;
	});

	// Скрученная ножка нити от центра между гвоздиками к карандашу
	let twistedStem = $derived.by(() => {
		const twistCount = Math.floor(current.t * 1.5);
		const sx = current.centerPx;
		const sy = 0;
		const dx = current.px - sx;
		const dy = current.py - sy;
		const len = Math.hypot(dx, dy);

		if (len < 2 || twistCount === 0) {
			return { blue: '', red: '', hasTwist: false };
		}

		const nx = -dy / len;
		const ny = dx / len;
		const amp = Math.min(3.6, 1.8 + current.t * 0.25) * (1 - 0.5 * current.spiral);
		const steps = Math.max(18, twistCount * 10);

		let blue = '';
		let red = '';
		for (let i = 0; i <= steps; i++) {
			const s = i / steps;
			const env = Math.sin(s * Math.PI);
			const wave = Math.sin(s * twistCount * Math.PI) * amp * env;
			const bx = sx + dx * s + nx * wave;
			const by = dy * s + ny * wave;
			const rx = sx + dx * s - nx * wave;
			const ry = dy * s - ny * wave;

			blue += i === 0 ? `M ${bx.toFixed(1)} ${by.toFixed(1)}` : ` L ${bx.toFixed(1)} ${by.toFixed(1)}`;
			red += i === 0 ? `M ${rx.toFixed(1)} ${ry.toFixed(1)}` : ` L ${rx.toFixed(1)} ${ry.toFixed(1)}`;
		}
		return { blue, red, hasTwist: true };
	});

	function setPreset(targetTurns) {
		isPlaying = false;
		turns = targetTurns;
		phaseAngle = -Math.PI / 2 + targetTurns * Math.PI * 2;
	}

	function togglePlay() {
		if (isPlaying) {
			isPlaying = false;
			return;
		}
		if (turns >= MAX_TURNS - 0.01) {
			turns = 0;
			phaseAngle = -Math.PI / 2;
		}
		isPlaying = true;
	}

	function resetWidget() {
		isPlaying = false;
		turns = 0;
		phaseAngle = -Math.PI / 2;
	}

	$effect(() => {
		if (!isPlaying) return;
		let last = performance.now();

		function loop(now) {
			if (!isPlaying) return;
			const dt = Math.min((now - last) / 1000, 0.05);
			last = now;

			// Ускоряем угловую скорость при падении на "звезду" (как по закону Кеплера!)
			const speedBoost = 1 + current.spiral * 1.4;
			const dAngle = dt * 3.1 * speedBoost;
			phaseAngle += dAngle;
			turns = Math.min(MAX_TURNS, turns + dAngle / (Math.PI * 2));

			if (turns >= MAX_TURNS) {
				turns = MAX_TURNS;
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
			<button class="z-widget-btn play-btn" class:active={isPlaying} onclick={togglePlay}>
				{isPlaying ? 'Пауза' : 'Пуск'}
			</button>
			<button
				class="z-widget-btn"
				class:active={!isPlaying && current.t < 0.5}
				onclick={() => setPreset(0)}
			>
				1. Эллипс (e = 0.60)
			</button>
			<button
				class="z-widget-btn"
				class:active={!isPlaying && current.t >= 4.5 && current.t <= 5.2}
				onclick={() => setPreset(5.0)}
			>
				2. Почти круг (e ≈ 0.05)
			</button>
			<button
				class="z-widget-btn"
				class:active={!isPlaying && current.t > 7.5}
				onclick={() => setPreset(MAX_TURNS)}
			>
				3. Спираль катастрофы
			</button>
		</div>

		<div class="z-widget-group" style="font-family: var(--w-font-mono); font-size: 0.78rem;">
			<span>Эксцентриситет e: <strong>{current.ecc.toFixed(2)}</strong></span>
			<span style="color: var(--w-text-dim);">|</span>
			<span style="color: {current.lifeLeftPct === 0 ? 'var(--w-accent-err)' : 'var(--w-accent)'};">
				До срыва: <strong>{current.lifeLeftPct}%</strong>
			</span>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg
			class="z-widget-svg"
			viewBox="-230 -165 460 330"
			ondblclick={resetWidget}
			role="img"
			aria-label="Сближение подвижного гвоздика на шкале, уменьшение эксцентриситета эллипса до круга и спиральное падение на гвоздики"
		>
			<!-- Поверхность стола -->
			<rect
				x="-215"
				y="-155"
				width="430"
				height="310"
				rx="6"
				fill="rgba(255, 255, 255, 0.015)"
				stroke="var(--w-border)"
				stroke-width="1"
			/>

			<!-- Оси -->
			<line x1="-200" y1="0" x2="200" y2="0" stroke="var(--w-border-control)" stroke-dasharray="4 4" />
			<line x1="0" y1="-148" x2="0" y2="148" stroke="var(--w-border-control)" stroke-dasharray="4 4" />

			<!-- Мгновенный опорный эллипс (пунктир — показывает текущую форму орбиты с эксцентриситетом e) -->
			{#if !current.isFinished}
				<ellipse
					cx={current.centerPx}
					cy="0"
					rx={current.aCm * SCALE}
					ry={current.bCm * SCALE}
					fill="none"
					stroke="var(--w-border-control)"
					stroke-width="1.1"
					stroke-dasharray="3 4"
					opacity="0.55"
				/>
			{/if}

			<!-- Прочерченная траектория (от эллипса к окружности и далее в сходящуюся спираль) -->
			{#if trailPath}
				<path
					d={trailPath}
					fill="none"
					stroke={current.isCatastrophe ? 'var(--w-accent-err)' : 'var(--w-text-main)'}
					stroke-width="2.2"
					stroke-linecap="round"
				/>
			{/if}

			<!-- Планка со шкалой отсчёта времени до катастрофы и прорезью для подвижного гвоздика -->
			<g transform="translate(0, 0)">
				<rect
					x="-127"
					y="-11"
					width="254"
					height="22"
					rx="3"
					fill="#292520"
					stroke="#78716c"
					stroke-width="1.3"
				/>

				<!-- Прорезь-направляющая для скольжения правого гвоздика -->
				<rect
					x={F1_X_CM * SCALE}
					y="-2.5"
					width={(F2_START_CM - F1_X_CM) * SCALE}
					height="5"
					rx="2.5"
					fill="#141210"
					stroke="#57534e"
					stroke-width="0.8"
				/>

				<!-- Шкала обратного отсчёта на линейке (зелёная -> оранжевая -> красная зона) -->
				<line
					x1={F1_X_CM * SCALE}
					y1="0"
					x2={current.f2Px}
					y2="0"
					stroke={current.lifeLeftPct > 30 ? 'var(--w-accent)' : 'var(--w-accent-err)'}
					stroke-width="2.5"
					opacity="0.8"
				/>

				<!-- Деления шкалы на планке -->
				{#each Array.from({ length: 23 }, (_, i) => -110 + i * 10) as tickX}
					<line
						x1={tickX}
						y1="11"
						x2={tickX}
						y2={tickX % 50 === 0 ? 4 : 7}
						stroke="#a8a29e"
						stroke-width="0.9"
					/>
				{/each}
			</g>

			<!-- НИТЬ:
			     1. Прямые плечи от гвоздиков f1Px и f2Px к точке схождения centerPx.
			     2. Намотка на шляпки гвоздиков на этапе катастрофы (spiral > 0).
			     3. Скрученная ветвь к карандашу. -->
			<line
				x1={current.f1Px}
				y1="0"
				x2={current.centerPx}
				y2="0"
				stroke="var(--w-accent-cold)"
				stroke-width="2.4"
			/>
			<line
				x1={current.f2Px}
				y1="0"
				x2={current.centerPx}
				y2="0"
				stroke="var(--w-accent-err)"
				stroke-width="2.4"
			/>

			<!-- Витки нити, накручивающиеся на шляпки сблизившихся гвоздиков (этап катастрофы) -->
			{#if current.spiral > 0.05}
				<ellipse
					cx={current.centerPx}
					cy="0"
					rx={8 + current.spiral * 4}
					ry={5 + current.spiral * 3}
					fill="none"
					stroke="var(--w-accent-err)"
					stroke-width={1.5 + current.spiral * 2}
					opacity="0.85"
				/>
				<ellipse
					cx={current.centerPx}
					cy="0"
					rx={6 + current.spiral * 2.5}
					ry={4 + current.spiral * 2}
					fill="none"
					stroke="var(--w-accent-cold)"
					stroke-width={1.2 + current.spiral * 1.5}
					stroke-dasharray="3 2"
				/>
			{/if}

			{#if !twistedStem.hasTwist}
				<line
					x1={current.f1Px}
					y1="0"
					x2={current.px}
					y2={current.py}
					stroke="var(--w-accent-cold)"
					stroke-width="2.4"
				/>
				<line
					x1={current.f2Px}
					y1="0"
					x2={current.px}
					y2={current.py}
					stroke="var(--w-accent-err)"
					stroke-width="2.4"
				/>
			{:else}
				<path
					d={twistedStem.blue}
					fill="none"
					stroke="var(--w-accent-cold)"
					stroke-width="2.2"
					stroke-linecap="round"
				/>
				<path
					d={twistedStem.red}
					fill="none"
					stroke="var(--w-accent-err)"
					stroke-width="2.2"
					stroke-linecap="round"
				/>
			{/if}

			<!-- Неподвижный левый гвоздик с приподнятой шляпкой (F1) -->
			<g transform={`translate(${current.f1Px}, 0)`}>
				<circle r="5.5" fill="var(--w-bg-card)" stroke="var(--w-accent-cold)" stroke-width="2.2" />
				<circle r="2.2" fill="var(--w-text-main)" />
				<text x="-8" y="-14" text-anchor="end" fill="var(--w-accent-cold)" font-size="10" font-weight="700">
					F₁ (упор)
				</text>
			</g>

			<!-- Подвижный правый гвоздик (F2 — ползунок на шкале) -->
			<g transform={`translate(${current.f2Px}, 0)`}>
				<circle r="5.5" fill="var(--w-bg-card)" stroke="var(--w-accent-err)" stroke-width="2.2" />
				<circle r="2.2" fill="var(--w-text-main)" />
				{#if !current.isCatastrophe}
					<text x="8" y="-14" text-anchor="start" fill="var(--w-accent-err)" font-size="10" font-weight="700">
						← F₂
					</text>
				{/if}
			</g>

			<!-- Подпись под шкалой планки -->
			<text
				x="0"
				y="24"
				text-anchor="middle"
				fill={current.isCatastrophe ? 'var(--w-accent-err)' : 'var(--w-text-muted)'}
				font-size="10"
				font-weight={current.isCatastrophe ? '700' : '400'}
			>
				{#if current.isCatastrophe}
					Гвоздики сошлись — нить наматывается на шляпки (спиральный коллапс!)
				{:else}
					Шкала планки отмеряет сближение F₂ → F₁ (остаток хода: {current.lifeLeftPct}%)
				{/if}
			</text>

			<!-- Карандаш ("планета") -->
			<g transform={`translate(${current.px}, ${current.py})`}>
				<circle r="7.5" fill="#f59e0b" stroke="#b45309" stroke-width="1.5" />
				<circle r="4.5" fill="#e2d8c3" />
				<circle r="1.8" fill="#181613" />
			</g>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if current.t < 0.5}
				<b>Старт (эллипс, e = 0.60):</b> правый гвоздик F₂ ещё на краю планки; нажмите «Пуск», чтобы запустить сближение.
			{:else if !current.isCatastrophe}
				<b>Компенсация сближением (e = {current.ecc.toFixed(2)}):</b> скользящий гвоздик F₂ уменьшает расстояние между фокусами, превращая вытянутый эллипс почти в круг.
			{:else}
				<b style="color: var(--w-accent-err);">Финал элломеры (спираль падения):</b>
				гвоздики сошлись вплотную, нить накручивается на их шляпки, и «планета» по спирали падает на «звезду».
			{/if}
		</span>
	</div>
</div>
