// Sound on the iPhone and the iPad, where every browser is WebKit. Elsewhere
// this changes nothing. Copied to web/ by tool/bootstrap_platforms.sh.
(() => {
  // 1. The silent mode of the device mutes the sounds of web pages, unless
  // the page says that sound is what it is for. The microphone needs a type of
  // its own.
  const session = navigator.audioSession;
  const devices = navigator.mediaDevices;
  if (session) {
    let listening = 0;
    const update = () => {
      session.type = listening > 0 ? 'play-and-record' : 'playback';
    };
    update();
    if (devices && devices.getUserMedia) {
      const getUserMedia = devices.getUserMedia.bind(devices);
      devices.getUserMedia = async (constraints) => {
        listening++;
        update();
        let live = 1;
        const release = () => {
          if (--live > 0) return;
          listening--;
          update();
        };
        try {
          const stream = await getUserMedia(constraints);
          const tracks = stream.getTracks();
          live = tracks.length;
          for (const track of tracks) {
            let over = false;
            const end = () => {
              if (!over) release();
              over = true;
            };
            const stop = track.stop.bind(track);
            // stop() does not send "ended".
            track.stop = () => {
              stop();
              end();
            };
            track.addEventListener('ended', end);
          }
          return stream;
        } catch (error) {
          release();
          throw error;
        }
      };
    }
  }

  // 2. A call, the lock screen or another app interrupts the sound, and it
  // does not always come back. The audio engine (miniaudio) only wakes its
  // output at the first tap: do it at each one.
  const wake = () => {
    const engine = window.miniaudio;
    if (!engine || !engine.devices) return;
    for (const device of engine.devices) {
      const context = device && device.webaudio;
      if (!context || device.state !== engine.device_state.started) continue;
      if (context.state === 'running' || context.state === 'closed') continue;
      // WebKit can ignore resume() alone after an interruption.
      if (context.state === 'interrupted') context.suspend().catch(() => {});
      context.resume().catch(() => {});
    }
  };
  for (const type of ['touchend', 'click']) {
    document.addEventListener(type, wake, true);
  }
})();
