import Pkg
try
  using Tachikoma
  using Printf
  using RuntimeGeneratedFunctions
catch
  println("Installing requisite packages")
  Pkg.add("Tachikoma")
  Pkg.add("RuntimeGeneratedFunctions")
  using Tachikoma
  using Printf
  using RuntimeGeneratedFunctions
end
RuntimeGeneratedFunctions.init(@__MODULE__)
@tachikoma_app

set_theme!(NEUROMANCER)

function compose(f,n::Int64)
  if n == 1
    return f
  else
    return f ∘ compose(f,n-1)
  end
end

function mandel(z)
  return z[1]^2+z[2], z[2]
end

mb(z,c) = compose(mandel,10)((z,c))[1]

# 1. Define your model
@kwdef mutable struct mymodel <: Model
  t = 0
  quit = false
  equation = TextInput(text="",label="Equation:",focused=true)
  center = Float64[0,0]
  scale = 0.1
  movestrength = 50
  lm = false
end

should_quit(m::mymodel) = m.quit

macro genfunc(foo)
  c = Meta.parse(foo)
  return :((x,y)-> $c)
end

# 2. Handle events with pattern matching
function update!(m::mymodel, evt::KeyEvent)
    if !handle_key!(m.equation,evt)
      if (evt.key == :escape)
          m.quit = true
      elseif (evt.key ==:enter)
          m.equation.focused = ~m.equation.focused
      elseif (evt.key == :tab)
          m.scale = 0.1
          m.center = Float64[0,0]
      elseif (evt.key == :char)
          if (evt.char == 'w')
            m.center[2] += m.movestrength*m.scale
          elseif (evt.char == 's')
            m.center[2] -= m.movestrength*m.scale
          elseif (evt.char == 'a')
            m.center[1] -= m.movestrength*m.scale
          elseif (evt.char == 'd')
            m.center[1] += m.movestrength*m.scale
          elseif (evt.char == 'q')
            m.scale *= 1.5
          elseif (evt.char == 'e')
            m.scale /= 1.5
          end
      end
    end
end

# 3. Render the UI
function view(m::mymodel, f::Frame)
    m.t += 1
    buf = f.buffer
    b = Block(title="Graphy - [Esc] to exit - [Tab] to reset view - [Enter] to switch between viewport and editor - [WASD] to navigate viewport - [E/Q] zoom in/out")
    inner = render(b,f.area,buf)
    cols = split_layout(Layout(Vertical, [Fill(), Fixed(1), Fixed(3)]),inner)
    # graph = render(Block(),cols[1],buf)
    rows = split_layout(Layout(Horizontal, [Fixed(15),Fill()]),cols[1])
    graph = rows[2]
    xbound = 0:graph.width*2-1
    xmiddle = xbound[length(xbound)÷2]
    ybound = 0:graph.height*4-1
    ymiddle = ybound[length(ybound)÷2]
    if m.equation.focused == false
      func = (x,y)->false
      try
        k = Expr(:->, :((x,y,theta,r,t)),Meta.parse(value(m.equation)))
        func = @RuntimeGeneratedFunction(k)
      catch
      end
      c = Canvas(graph.width,graph.height,style=tstyle(:primary))
      try
        Threads.@threads for x in xbound
          for y in ybound
            cx = (x-xmiddle)*m.scale + m.center[1]
            cy = -(y-ymiddle)*m.scale + m.center[2]
            theta = mod(atan(cy,cx),2pi)
            r = sqrt(cx^2+cy^2)
            v = func(cx,cy,theta,r,m.t)
            if v
              set_point!(c,x,y)
            end
          end
        end
      catch
      end
      render(c,graph,buf)
    end
    scale = rows[1]
    scale = render(Block(title="Y axis"),scale,buf)
    ybtm = (-ymiddle * m.scale + m.center[2])
    set_string!(buf,scale.x,scale.y+scale.height - 1,@sprintf("%e",ybtm),tstyle(:primary))
    ytop = (ymiddle * m.scale + m.center[2])
    set_string!(buf,scale.x,scale.y,@sprintf("%e",ytop),tstyle(:primary))
    render(StatusBar(
        left=[Span("X-Axis         $(@sprintf("%e",-xmiddle * m.scale + m.center[1]))", tstyle(:primary))],
        right=[Span(@sprintf("%e",xmiddle * m.scale + m.center[1]), tstyle(:primary))],
    ), cols[2], buf)
    eq = render(Block(),cols[3],buf)
    render(m.equation,eq,buf)
end

app(mymodel())
