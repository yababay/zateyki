<script>
	import { onMount } from 'svelte';
	import '#lib/styles/widget.scss';

	let vRatio = $state(0.35); // отношение скорости частицы к скорости света (v / c)
	let paused = $state(false);
	let time = $state(0);

	let animId = 0;
	let lastTs = 0;

	const presets = Array(
		{ label: 'Медленный (0.20c)', val: 0.2 },
		{ label: 'Средний (0.45c)', val: 0.45 },
		{ label: 'Быстрый (0.75c)', val: 0.75 }
	);

	// Параметры SVG-холста (в едином формате 580x250)
	const width = 580;
	const height = 250;
	const padX = 28;
	const trackWidth = 524; // width - 2 * padX
	const centerY = 132;
	const amplitude = 36;
	const cPixels = 95; // условная скорость света в пикселях/сек

	// Релятивистские и волновые величины
	const gamma = $derived(1 / Math.sqrt(1 - vRatio * vRatio));
	const vPhaseRatio = $derived(1 / vRatio);
	const clockPercent = $derived(Math.round((1 / gamma) * 100));
	const waveNumber = $derived(gamma * vRatio * 4.4);
	const waveOmega = $derived(gamma * 4.4);
	const relLambda = $derived((1 / (gamma * vRatio)).toFixed(2));

	// Координата X электрона (зациклена по ширине дорожки)
	const particleX = $derived(padX + ((time * vRatio * cPixels) % trackWidth));

	// Фаза волны в точке нахождения электрона:
	// при x = v * t совпадает с фазой его внутренних «часов»!
	const phaseAtParticle = $derived(
		waveNumber * ((particleX - padX) / 52) - waveOmega * time
	);
	const particleY = $derived(centerY - Math.sin(phaseAtParticle) * amplitude);

	// Путь синусоиды фазовой волны
	const wavePath = $derived.by(() => {
		let d = '';
		for (let x = padX; x <= width - padX; x += 4) {
			const phi = waveNumber * ((x - padX) / 52) - waveOmega * time;
			const y = centerY - Math.sin(phi) * amplitude;
			d += x === padX ? `M ${x} ${y.toFixed(1)}` : ` L ${x} ${y.toFixed(1)}`;
		}
		return d;
	});

	// Позиция помеченного гребня фазовой волны (движется со скоростью c^2 / v)
	const crestX = $derived.by(() => {
		const raw = ((waveOmega * time) / waveNumber) * 52;
		const wrapped = ((raw % trackWidth) + trackWidth) % trackWidth;
		return padX + wrapped;
	});

	// Координаты кончика стрелки «внутренних часов» электрона
	const handX = $derived(Math.cos(phaseAtParticle) * 11);
	const handY = $derived(-Math.sin(phaseAtParticle) * 11);

	function tick(ts) {
		if (!lastTs) lastTs = ts;
		const dt = Math.min((ts - lastTs) / 1000, 0.05);
		lastTs = ts;
		if (!paused) {
			time += dt;
		}
		animId = requestAnimationFrame(tick);
	}

	onMount(() => {
		animId = requestAnimationFrame(tick);
		return () => cancelAnimationFrame(animId);
	});

	function togglePause() {
		paused = !paused;
	}

	function setPreset(val) {
		vRatio = val;
	}
</script>
<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<button type="button" class="z-widget-btn play-btn" onclick={togglePause}>
				{paused ? '▶ Пуск' : '⏸ Пауза'}
			</button>
			<span class="z-widget-label">Скорость электрона v:</span>
			<input type="range" min="0.15" max="0.85" step="0.01" bind:value={vRatio} />
			<span class="z-widget-label"><b>{vRatio.toFixed(2)}c</b></span>
		</div>

		<div class="z-widget-group">
			{#each presets as item}
				<button
					type="button"
					class="z-widget-btn"
					class:active={Math.abs(vRatio - item.val) < 0.02}
					onclick={() => setPreset(item.val)}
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
			aria-label="Волна-пилот де Бройля: синхронизация внутренних часов электрона и сверхсветовой фазовой волны"
		>
			<!-- Заголовок сцены -->
			<text
				x="290"
				y="20"
				text-anchor="middle"
				fill="var(--w-text-main)"
				font-size="9.5"
				font-weight="700"
			>
				Синхронизация внутренних «часов» электрона и фазовой волны-пилота
			</text>

			<!-- Верхняя телеметрия (3 показателя) -->
			<rect
				x="24"
				y="30"
				width="170"
				height="34"
				rx="5"
				fill="rgba(56, 189, 248, 0.08)"
				stroke="var(--w-accent-cold)"
				stroke-width="0.8"
			/>
			<text x="109" y="43" text-anchor="middle" fill="var(--w-text-muted)" font-size="7.8">
				Скорость фазовой волны (c² / v)
			</text>
			<text
				x="109"
				y="57"
				text-anchor="middle"
				fill="var(--w-accent-cold)"
				font-size="10"
				font-weight="700"
			>
				Vфаз = {vPhaseRatio.toFixed(2)} c (&gt; c!)
			</text>

			<rect
				x="205"
				y="30"
				width="170"
				height="34"
				rx="5"
				fill="rgba(239, 68, 68, 0.08)"
				stroke="var(--w-accent-err)"
				stroke-width="0.8"
			/>
			<text x="290" y="43" text-anchor="middle" fill="var(--w-text-muted)" font-size="7.8">
				Темп внутренних «часов» (1 / γ)
			</text>
			<text
				x="290"
				y="57"
				text-anchor="middle"
				fill="var(--w-accent-err)"
				font-size="10"
				font-weight="700"
			>
				{clockPercent}% от покоя
			</text>

			<rect
				x="386"
				y="30"
				width="170"
				height="34"
				rx="5"
				fill="rgba(245, 158, 11, 0.08)"
				stroke="var(--w-accent)"
				stroke-width="0.8"
			/>
			<text x="471" y="43" text-anchor="middle" fill="var(--w-text-muted)" font-size="7.8">
				Длина волны де Бройля (λ = h / p)
			</text>
			<text
				x="471"
				y="57"
				text-anchor="middle"
				fill="var(--w-accent)"
				font-size="10"
				font-weight="700"
			>
				λ = {relLambda} усл. ед.
			</text>

			<!-- Ось распространения -->
			<line
				x1={padX}
				y1={centerY}
				x2={width - padX}
				y2={centerY}
				stroke="var(--w-border-control)"
				stroke-width="1"
				stroke-dasharray="3,3"
			/>

			<!-- Вертикальный луч синхронизации через текущий центр электрона -->
			<line
				x1={particleX}
				y1="74"
				x2={particleX}
				y2="206"
				stroke="var(--w-accent)"
				stroke-width="1"
				stroke-dasharray="2.5,2.5"
				opacity="0.55"
			/>

			<!-- Фазовая волна де Бройля -->
			<path
				d={wavePath}
				fill="none"
				stroke="var(--w-accent-cold)"
				stroke-width="2.2"
				opacity="0.9"
			/>

			<!-- Маркер одного гребня фазовой волны -->
			<g transform="translate({crestX}, {centerY - amplitude})">
				<circle r="4.5" fill="var(--w-accent-cold)" stroke="var(--w-bg-stage)" stroke-width="1.2" />
				<text
					y="-9"
					text-anchor="middle"
					fill="var(--w-accent-cold)"
					font-size="8"
					font-weight="700"
				>
					гребень ({vPhaseRatio.toFixed(1)}c)
				</text>
			</g>

			<!-- Электрон и его «внутренние часы» -->
			<g transform="translate({particleX}, {particleY})">
				<circle r="17" fill="rgba(245, 158, 11, 0.16)" />
				<circle
					r="13.5"
					fill="var(--w-bg-card)"
					stroke="var(--w-accent)"
					stroke-width="2"
				/>
				<!-- Стрелка внутренних часов -->
				<line
					x1="0"
					y1="0"
					x2={handX}
					y2={handY}
					stroke="var(--w-accent-err)"
					stroke-width="2"
					stroke-linecap="round"
				/>
				<circle r="2.2" fill="var(--w-accent-err)" />
				<text
					y="27"
					text-anchor="middle"
					fill="var(--w-text-main)"
					font-size="8.5"
					font-weight="700"
				>
					электрон ({vRatio.toFixed(2)}c)
				</text>
			</g>

			<!-- Нижняя легенда на сцене -->
			<text x="290" y="234" text-anchor="middle" fill="var(--w-text-dim)" font-size="8.1">
				Стрелка вверх = гребень волны • Стрелка вниз = впадина • Часы частицы и волна всегда в такт
			</text>
		</svg>
	</div>

	<div class="z-widget-footer">
		<div>
			<b>Как читать прибор:</b> голубая точка на гребне пролетает экран в {vPhaseRatio.toFixed(1)} раза быстрее света, обгоняя янтарный электрон. Но красная стрелка внутри электрона вращается так, что в момент прохода гребня всегда смотрит строго вверх — фаза волны и внутренние часы частицы сцеплены намертво.
		</div>
	</div>
</div>
