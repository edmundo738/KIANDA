import { MeshBasicNodeMaterial } from 'three/webgpu';
import { float, positionLocal, positionWorld, smoothstep, sin, cos, time, vec3 } from 'three/tsl';

/** TSL vertex deformation, supported by Three.js WebGPURenderer and WebGLRenderer. */
export function makeWindSpriteMaterial(map, amplitude = 0.08, phase = 0) {
  const material = new MeshBasicNodeMaterial({
    map,
    transparent: true,
    alphaTest: 0.035,
    side: 2,
    depthWrite: false,
  });
  const p = positionLocal;
  // Pin the bottom edge to the ground; let the upper canopy/leaves catch gusts.
  const height = smoothstep(float(-0.62), float(0.62), p.y);
  const weight = height.mul(height);
  const gust = sin(time.mul(1.05).add(positionWorld.x.mul(0.43)).add(positionWorld.z.mul(0.31)).add(float(phase)));
  const secondary = cos(time.mul(0.73).add(positionWorld.z.mul(0.6)).add(float(phase * 1.7)));
  const swayX = gust.mul(weight).mul(float(amplitude));
  const swayZ = secondary.mul(weight).mul(float(amplitude * 0.23));
  material.positionNode = p.add(vec3(swayX, float(0), swayZ));
  material.needsUpdate = true;
  return material;
}
