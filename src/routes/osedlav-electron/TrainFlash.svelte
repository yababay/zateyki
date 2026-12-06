<script>
	import '#lib/styles/widget.scss';

	let frame = $state('platform'); // 'platform' | 'train'
	let beta = $state(0.5);
	let isPlaying = $state(true);
	let time = $state(0);

	let gamma = $derived(1 / Math.sqrt(1 - beta * beta));

	// Геометрия сцены
	const BASE_HALF_LEN = 120; // полудлина вагона в собственной системе (240 px целиком)
	const C_SPEED = 140;       // визуальная скорость света (px/s)
	const START_X = 210;       // координата центра вагона в момент вспышки t = 0

	let vPx = $derived(beta * C_SPEED);
	// Длина вагона: в системе вагона — полная, с перрона — сжатая в gamma раз
	let halfLen = $derived(frame === 'train' ? BASE_HALF_LEN : BASE_HALF_LEN / gamma);

	let sim = $derived.by(() => {
		// Время достижения левой (tLeft) и правой (tRight) дверей с момента вспышки
		const tLeft =
			frame === 'train' ? BASE_HALF_LEN / C_SPEED : halfLen / (C_SPEED + vPx);
		const tRight =
			frame === 'train' ? BASE_HALF_LEN / C_SPEED : halfLen / (C_SPEED - vPx);

		// Полный цикл с небольшой паузой после второго попадания, чтобы рассмотреть результат
		const cycleDuration = tRight + 1.1;
		const t = time % cycleDuration;

		// Позиция центра вагона
		const trainCenterX = frame === 'train' ? 320 : START_X + vPx * t;
		const leftDoorX = trainCenterX - halfLen;
		const rightDoorX = trainCenterX + halfLen;

		// Точка вспышки в пространстве текущего наблюдателя
		const flashOriginX = frame === 'train' ? 320 : START_X;

		// Текущие координаты фронтов света (останавливаются при ударе о дверь)
		const leftPhotonX =
			t <= tLeft
				? flashOriginX - C_SPEED * t
				: (frame === 'train' ? 320 - BASE_HALF_LEN : START_X + vPx * tLeft - halfLen);

		const rightPhotonX =
			t <= tRight
				? flashOriginX + C_SPEED * t
				: (frame === 'train' ? 320 + BASE_HALF_LEN : START_X + vPx * tRight + halfLen);

		// Сдвиг шпал на перроне (в системе вагона перрон едет влево)
		const sleeperShift = frame === 'train' ? -vPx * t : 0;

		return {
			t,
			tLeft,
			tRight,
			hitLeft: t >= tLeft,
			hitRight: t >= tRight,
			trainCenterX,
			leftDoorX,
			rightDoorX,
			flashOriginX,
			leftPhotonX,
			rightPhotonX,
			sleeperShift,
			deltaT: (tRight - tLeft).toFixed(2)
		};
	});

	// Генератор шпал для ощущения движения перрона
	let sleepers = $derived.by(() => {
		const step = 40;
		const count = 19;
		const offset = ((sim.sleeperShift % step) + step) % step;
		return Array.from({ length: count }, (_, i) => -40 + offset + i * step);
	});

	$effect(() => {
		if (!isPlaying) return;
		let rafId;
		let lastTs = performance.now();

		const tick = (now) => {
			time += (now - lastTs) / 1000;
			lastTs = now;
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
				class:active={frame === 'platform'}
				onclick={() => {
					frame = 'platform';
					time = 0;
				}}
			>
				Перрон
			</button>
			<button
				class="z-widget-btn"
				class:active={frame === 'train'}
				onclick={() => {
					frame = 'train';
					time = 0;
				}}
			>
				Пассажир в вагоне
			</button>
		</div>

		<label class="z-widget-group">
			<span class="z-widget-label">v = {(beta * 100).toFixed(0)}% c</span>
			<input type="range" min="0" max="0.7" step="0.05" bind:value={beta} />
		</label>

		<div class="z-widget-group">
			<button class="z-widget-btn play-btn" onclick={() => (isPlaying = !isPlaying)}>
				{isPlaying ? 'Пауза' : 'Пуск'}
			</button>
			<button class="z-widget-btn" onclick={() => (time = 0)}>Заново</button>
		</div>
	</div>

	<div class="z-widget-stage">
		<svg viewBox="0 0 640 225" class="z-widget-svg">
			<!-- Полотно перрона и шпалы -->
			<line x1="0" y1="168" x2="640" y2="168" stroke="var(--w-border-control)" stroke-width="2" />
			{#each sleepers as sx (sx)}
				<line x1={sx} y1="168" x2={sx - 8} y2="178" stroke="var(--w-border-control)" stroke-width="2" />
			{/each}

			<!-- Маркер точки вспышки в пространстве наблюдателя -->
			<line
				x1={sim.flashOriginX}
				y1="44"
				x2={sim.flashOriginX}
				y2="168"
				stroke="var(--w-text-dim)"
				stroke-dasharray="3 3"
			/>
			<text x={sim.flashOriginX} y="36" fill="var(--w-text-dim)" font-size="11" text-anchor="middle">
				Точка вспышки
			</text>

			<!-- Корпус вагона -->
			<rect
				x={sim.leftDoorX}
				y="64"
				width={halfLen * 2}
				height="88"
				rx="6"
				fill="var(--w-bg-card)"
				stroke="var(--w-border-control)"
				stroke-width="2"
			/>

			<!-- Колёса -->
			<circle cx={sim.leftDoorX + 22} cy="159" r="8" fill="var(--w-bg-stage)" stroke="var(--w-text-dim)" stroke-width="2" />
			<circle cx={sim.rightDoorX - 22} cy="159" r="8" fill="var(--w-bg-stage)" stroke="var(--w-text-dim)" stroke-width="2" />

			<!-- Лампа в центре вагона -->
			<circle cx={sim.trainCenterX} cy="108" r="5" fill="var(--w-accent)" />
			<text x={sim.trainCenterX} y="56" fill="var(--w-text-muted)" font-size="11" text-anchor="middle">
				Центр вагона
			</text>

			<!-- Левая дверь (датчик А) -->
			<line
				x1={sim.leftDoorX}
				y1="68"
				x2={sim.leftDoorX}
				y2="148"
				stroke={sim.hitLeft ? 'var(--w-accent)' : 'var(--w-text-dim)'}
				stroke-width={sim.hitLeft ? '4' : '2'}
			/>
			{#if sim.hitLeft}
				<circle cx={sim.leftDoorX} cy="108" r="11" fill="var(--w-accent)" opacity="0.3" />
				<text x={sim.leftDoorX - 8} y="82" fill="var(--w-accent)" font-size="11" font-weight="700" text-anchor="end">
					1-й удар!
				</text>
			{/if}

			<!-- Правая дверь (датчик Б) -->
			<line
				x1={sim.rightDoorX}
				y1="68"
				x2={sim.rightDoorX}
				y2="148"
				stroke={sim.hitRight ? 'var(--w-accent-cold)' : 'var(--w-text-dim)'}
				stroke-width={sim.hitRight ? '4' : '2'}
			/>
			{#if sim.hitRight}
				<circle cx={sim.rightDoorX} cy="108" r="11" fill="var(--w-accent-cold)" opacity="0.3" />
				<text x={sim.rightDoorX + 8} y="82" fill="var(--w-accent-cold)" font-size="11" font-weight="700" text-anchor="start">
					{frame === 'train' || beta === 0 ? 'Тоже 1-й удар!' : '2-й удар!'}
				</text>
			{/if}

			<!-- Световые лучи и фотоны -->
			<line
				x1={sim.flashOriginX}
				y1="108"
				x2={sim.leftPhotonX}
				y2="108"
				stroke="var(--w-accent)"
				stroke-width="2"
			/>
			<circle cx={sim.leftPhotonX} cy="108" r="4" fill="var(--w-text-main)" />

			<line
				x1={sim.flashOriginX}
				y1="108"
				x2={sim.rightPhotonX}
				y2="108"
				stroke="var(--w-accent-cold)"
				stroke-width="2"
			/>
			<circle cx={sim.rightPhotonX} cy="108" r="4" fill="var(--w-text-main)" />
		</svg>
	</div>

	<div class="z-widget-footer">
		<span>
			{#if frame === 'train' || beta === 0}
				Для пассажира обе двери на равном расстоянии от лампы: свет приходит к ним <b>одновременно</b> (Δt = 0).
			{:else}
				С перрона задняя дверь едет <b>навстречу</b> свету, а передняя <b>убегает</b>: разница Δt = <b>{sim.deltaT} с</b>.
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
</style>
