import ggplotnim, numericalnim, std / [math, sequtils], arraymancer, ggplotnim/ggplot_vega

# our parameters in SI units
let g = 9.8
let M = 3.0
let m = 2.0
let a = 1.0
let l = 5.0
let μ = M/m
let γ = a/l

# Define second derivatives d^2(phi)/dt^2 and d(theta)/dt
proc ddotφ(t: float, u: Tensor[float]): float = 
  let (θ, φ, θdot, φdot) = (u[0], u[1], u[2], u[3])
  result = - (1/(1/3 + μ) * cos(θ+φ) * (γ * μ * φdot^2 * sin(θ+φ) + (1/2 + μ) * sin(θ)) + θdot^2 * sin(θ+φ) + sin(φ)) / # numerator
  (3/2 * γ - μ * γ * cos(θ+φ)^2 * 1/(1/3 + μ))  # denominator

proc ddotθ(t: float, u: Tensor[float]): float =
  let (θ, φ, θdot, φdot) = (u[0], u[1], u[2], u[3])
  result = 1/(1/3 + μ) * (μ * γ * cos(θ+φ) * ddotφ(t, u) - μ * γ * φdot^2 * sin(θ+φ) - (1/2 + μ) * sin(θ))

# derivative of our state vector "u"
proc du(t: float, u: Tensor[float], ctx: NumContext[Tensor[float], float]): Tensor[float] = # idk but we need ctx in there for some reason
  result = [u[2], u[3], ddotθ(t, u), ddotφ(t, u)].toTensor() # Return du as derivative of state vector

# Setting up the solveOde function
let t0 = 0.0
let tEnd = 10.0
let u0 = [0.0, 1.0, 2.0, 3.0].toTensor() 
let tspan = linspace(t0, tEnd, 1000)
let odeOptions = newODEoptions(tStart = t0, dtMax=1e-4, dtMin=1e-8, absTol=1e-10, relTol=1e-10)
let (t, u) = solveOde(du, u0, tspan, odeOptions, integrator="tsit54")

echo "Final state vector: ", u[^1][0], ", ", u[^1][1], ", ", u[^1][2], ", ", u[^1][3]

# u is a seq[Tensor[float]]
let theta = u.mapIt(it[0])
let thetadot = u.mapIt(it[2])
let phi = u.mapIt(it[1])
let phidot = u.mapIt(it[3])

var df = toDf(t, theta, thetadot, phi, phidot)
df = df.gather(["theta", "thetadot", "phi", "phidot"], key="Class", value="u")

ggplot(df, aes("t", "u", color="Class")) +
  geom_line() +
  ggtitle("Tsit54 Solution") +
  ggvega("images/tsit54_solution.html", show = false)

proc H(θ, φ, θdot, φdot: float): float =
  result = 1/6 * m * l^2 * θdot^2 + 1/2 * M * (l^2 * θdot^2 + 3/2 * a^2 * φdot^2 - 2 * l * a * θdot * φdot * cos(θ + φ)) - 
  1/2 * m * g * l * cos(θ) - M * g * (l * cos(θ) + a * cos(φ))

# We need to redimensionalize the angular velocities in rad/units times units/t_c seconds
let t_c = sqrt(l/g)
let Hs = u.mapIt(H(it[0], it[1], it[2]/t_c, it[3]/t_c)).toTensor()

var df2 = toDf(t, Hs)
ggplot(df2, aes("t", "Hs")) +
  geom_line() +
  ggtitle("Is this conserved :)") +
  ggvega("images/hamiltonian.html", show = false)


# # Define the derivative d(theta)/dt
# # Notice `y` is simply renamed to `theta`, and both type parameters are `float`
# proc dTheta(t: float, theta: float, ctx: NumContext[float, float]): float =
#   let alpha = ctx.fValues["alpha"]
#   let epsilon = ctx.fValues["epsilon"]
  
#   # Replace this right-hand side with your actual function f(t, theta)
#   result = alpha + epsilon * sin(theta - t)

# # Pack your constants into NumContext
# var ctx = newNumContext[float, float]()
# ctx.fValues["alpha"] = 1.5
# ctx.fValues["epsilon"] = 0.2

# # Set up initial conditions and time span
# let t0 = 0.0
# let tEnd = 10.0
# let theta0 = 0.0                  # Initial angle theta(0)
# let tspan = linspace(t0, tEnd, 100)
# let odeOptions = newODEoptions(tStart = t0)

# # Run the solver, passing `ctx` explicitly
# let (t, theta) = solveOde(dTheta, theta0, tspan, odeOptions, ctx = ctx, integrator = "tsit54")

# echo "Final theta: ", theta[^1]


# # proc ddotθ(t: float, alpha: float, epsilon: float, theta: float): float =
# #   -alpha * sin(theta) - epsilon * (sin(theta - 2*PI*t) + sin(theta + 2*PI*t))

# # proc theta(t: float, alpha: float, epsilon: float, theta: float): float = 
# #   let t0 = 0.0
# #   let tEnd = 10.0
# #   let thetaDot0 = 0.1 # initial condition
# #   let theta0: float64 = 0.2
# #   let tspan = linspace(t0, tEnd, 20)
# #   let odeOptions = newODEoptions(tStart = t0)
# #   let (t, thetaDot) = solveOde(dy, y0, tspan, odeOptions, integrator="tsit54")

# # proc theta(a, b: float) = 
# #   discard