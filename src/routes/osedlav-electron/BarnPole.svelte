<script>
	import '#lib/styles/widget.scss';

	let frame = $state('barn'); // 'barn' (сторож) | 'pole' (бегун с шестом)
	let beta = $state(0.75);
	let isPlaying = $state(true);
	let progress = $state(0); // время t от -1.6 до +1.6 (0 = момент совпадения центров)

	let gamma = $derived(1 / Math.sqrt(1 - beta * beta));

	// Собственные длины (в пикселях)
	const BARN_L0 = 160;
	const POLE_L0 = 220;
	const SPEED = 135; // визуальная скорость (px / ед. времени)
	const CENTER_X = 320;

	let vPx = $derived(beta * SPEED);

	// Длины в текущей системе отсчёта
	let barnLen = $derived(frame === 'barn' ? BARN_L0 : BARN_L0 / gamma);
	let poleLen = $derived(frame === 'pole' ? POLE_L0 : POLE_L0 / gamma);

	let sim = $derived.by(() => {
		// Координаты центров сарая и шеста при заданном t = progress
		const barnCenter = frame === 'barn' ? CENTER_X : CENTER_X - vPx * progress;
		const poleCenter = frame === 'pole' ? CENTER_X : CENTER_X + vPx * progress;

		const barnLeft = barnCenter - barnLen / 2;
		const barnRight = barnCenter + barnLen / 2;

		const poleLeft = poleCenter - poleLen / 2;
		const poleRight = poleCenter + poleLen / 2;

		// Моменты срабатывания левой и правой дверей (в системе сторожа оба = 0)
		// В системе бегуна: события на расстоянии x0 от центра сарая сдвигаются по времени на -beta * x0 / c
		// Здесь используем пропорциональный визуальный сдвиг для полной синхронизации с геометрией пролёта:
		// Правая дверь (вход для бегуна) хлопает, когда правый край сарая чуть правее правого конца шеста
		// Левая дверь (выход) хлопает, когда левый край сарая чуть левее левого конца шеста
		const tRightDoor =
			frame === 'barn' ? 0 : -(POLE_L0 / 2 - (BARN_L0 / gamma) / 2) / (vPx || 1) - 0.08;
		const tLeftDoor =
			frame === 'barn' ? 0 : +(POLE_L0 / 2 - (BARN_L0 / gamma) / 2) / (vPx || 1) + 0.08;

		const doorWindow = 0.16; // длительность вспышки закрытия двери
		const leftDoorClosed =
			beta >= 0.7 && Math.abs(progress - tLeftDoor) <= doorWindow;
		const rightDoorClosed =
			beta >= 0.7 && Math.abs(progress - tRightDoor) <= doorWindow;

		const fitsInside = poleLen <= barnLen;

		return {
			barnLeft,
			barnRight,
			poleLeft,
			poleRight,
			leftDoorClosed,
			rightDoorClosed,
			fitsInside
		};
	});

	$effect(() => {
		if (!isPlaying) return;
		let rafId;
		let lastTs = performance.now();

		const tick = (now) => {
			const dt = (now - lastTs) / 1000;
			lastTs = now;
			progress += dt * 0.95;
			if (progress > 1.7) progress = -1.7;
			rafId = requestAnimationFrame(tick);
		};

		rafId = requestAnimationFrame(tick);
		return () => cancelAnimationFrame(rafId);
	});
</script>

<div class="z-widget">
	<div class="z-widget-toolbar">
		<div class="z-widget-group">
			<span class="z-widget-label">Наблюдатель:</span>
			<button
				class="z-widget-btn"
				class:active={frame === 'barn'}
				onclick={() => (frame = 'barn')}
			>
				Сторож (сарай)
			</button>
			<button
				class="z-widget-btn"
				class:active={frame === 'pole'}
				onclick={() => (frame = 'pole')}
			>
				Бегун (шест)
			</button>
		</div>

		<label class="z-widget-group">
			<span class="z-widget-label">v = {(beta * 100).toFixed(0)}% c</span>
			<input type="range" min="0.2" max="0.85" step="0.05" bind:value={beta} />
		</label>

		<div class="z-widget-group">
			<button class="z-widget-btn play-btn" onclick={() => (isPlaying = !isPlaying)}>
				{isPlaying ? 'Пауза' : 'Пуск'}
			</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 640 220" class="z-widget-svg">
			<!-- Земля -->
			<line x1="20" y1="165" x2="620" y2="165" stroke="var(--w-border-control)" stroke-width="2" />

			<!-- Подписи размеров -->
			<text x="24" y="32" fill="var(--w-text-muted)" font-size="12">
				Сарай: <b>{Math.round(barnLen)} м</b> (собств. {BARN_L0} м) · Шест: <b>{Math.round(poleLen)} м</b> (собств. {POLE_L0} м)
			</text>

			<!-- Сарай (крыша и полупрозрачные стены, чтобы видеть шест внутри) -->
			<rect
				x={sim.barnLeft}
				y="74"
				width={barnLen}
				height="91"
				fill="var(--w-bg-card)"
				stroke="var(--w-border-control)"
				stroke-width="1.5"
				opacity="0.85"
			/>
			<!-- Двускатная крыша -->
			<polygon
				points="{sim.barnLeft - 8},74 {sim.barnLeft + barnLen / 2},46 {sim.barnRight + 8},74"
				fill="var(--w-bg-card)"
				stroke="var(--w-text-dim)"
				stroke-width="1.5"
			/>

			<!-- Шест (янтарный) -->
			<rect
				x={sim.poleLeft}
				y="114"
				width={poleLen}
				height="10"
				rx="5"
				fill="var(--w-accent)"
			/>
			<circle cx={sim.poleLeft} cy="119" r="4" fill="var(--w-text-main)" />
			<circle cx={sim.poleRight} cy="119" r="4" fill="var(--w-text-main)" />

			<!-- Левая дверь (вход для шеста) -->
			<line
				x1={sim.barnLeft}
				y1="74"
				x2={sim.barnLeft}
				y2="165"
				stroke={sim.leftDoorClosed ? 'var(--w-accent-cold)' : 'var(--w-text-dim)'}
				stroke-width={sim.leftDoorClosed ? '5' : '2'}
				stroke-dasharray={sim.leftDoorClosed ? 'none' : '5 4'}
			/>
			{#if sim.leftDoorClosed}
				<text x={sim.barnLeft - 8} y="92" fill="var(--w-accent-cold)" font-size="11" font-weight="700" text-anchor="end">
					Хлоп! (левая)
				</text>
			{/if}

			<!-- Правая дверь (выход) -->
			<line
				x1={sim.barnRight}
				y1="74"
				x2={sim.barnRight}
				y2="165"
				stroke={sim.rightDoorClosed ? 'var(--w-accent-cold)' : 'var(--w-text-dim)'}
				stroke-width={sim.rightDoorClosed ? '5' : '2'}
				stroke-dasharray={sim.rightDoorClosed ? 'none' : '5 4'}
			/>
			{#if sim.rightDoorClosed}
				<text x={sim.barnRight + 8} y="92" fill="var(--w-accent-cold)" font-size="11" font-weight="700" text-anchor="start">
					Хлоп! (правая)
				</text>
			{/if}

			<!-- Ручной скраббер времени прямо под землёй -->
			<foreignObject x="160" y="176" width="320" height="32">
				<div class="scrubber-box">
					<span>Кадр:</span>
					<input
						type="range"
						min="-1.7"
						max="1.7"
						step="0.02"
						bind:value={progress}
						oninput={() => (isPlaying = false)}
					/>
				</div>
			</foreignObject>
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if !sim.fitsInside && frame === 'barn'}
				При скорости {(beta * 100).toFixed(0)}% c шест ещё длиннее сарая — поднимите скорость до <b>70%+ c</b>, чтобы он поместился!
			{:else if frame === 'barn'}
				Для сторожа шест сжался короче сарая: в центр пролёта <b>обе двери хлопают одновременно</b>, не задев шест.
			{:else}
				Для бегуна сарай короче шеста, но двери срабатывают <b>по очереди</b>: сначала правая, затем левая.
			{/if}
		</span>
	</div>
</div>

<style lang="scss">
	input[type='range'] {
		accent-color: var(--w-accent);
		width: 110px;
		cursor: pointer;
	}

	.scrubber-box {
		display: flex;
		align-items: center;
		justify-content: center;
		gap: 0.5rem;
		font-size: 0.78rem;
		color: var(--w-text-dim);

		input[type='range'] {
			width: 210px;
		}
	}
</style>
